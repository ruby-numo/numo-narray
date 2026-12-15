module Numo
  class NArray
    # Return the elements in logical index order as a contiguous vector.
    def ravel
      return self.class.new(0) if size.zero?

      flat = flat_index_view
      flat.contiguous? ? flat : flat.dup
    end

    # Gather indices along an axis, or across the flattened array by default.
    # The shape of indices replaces the selected axis in the result.
    def take(indices, axis: nil, mode: :raise)
      source = axis.nil? || ndim.zero? ? flat_index_view : self
      axis = source.send(:check_axis, axis.nil? ? 0 : axis)
      source_shape = source.shape
      index_shape, positions = normalized_indices(indices, source_shape[axis], mode)
      result_shape = source_shape.dup
      result_shape[axis, 1] = index_shape
      return self.class.new(*result_shape) if result_shape.include?(0)

      refs = Array.new(source.ndim, true)
      refs[axis] = index_shape.empty? ? positions.first : positions
      selected = source[*refs]
      return selected unless selected.is_a?(NArray)

      index_shape.length > 1 ? selected.reshape(*result_shape) : selected.dup
    end

    # Assign values to flat indices, cycling through the supplied values.
    # Return self after assignment.
    def put(indices, values, mode: :raise)
      _, positions = normalized_indices(indices, size, mode)
      return self if positions.empty?

      source = self.class.cast(values)
      return self if source.size.zero?

      raise RuntimeError, "cannot write to frozen NArray" if frozen?

      repeated = source.take(positions.each_index.map { |i| i % source.size })
      allocate
      flat_index_view[positions] = repeated
      self
    end

    # Select entries or slices at the true positions of a vector mask.
    def compress(condition, axis: nil)
      mask = Bit.cast(condition)
      raise ArgumentError, "condition must be one-dimensional" unless mask.ndim == 1

      take(mask.where, axis: axis)
    end

    # Shift entries circularly. Without an axis, shift in flat index order.
    def roll(shift, axis: nil)
      shifts = Array(shift)
      unless shifts.all? { |amount| amount.is_a?(Integer) }
        raise ArgumentError, "shifts must be integers"
      end

      if axis.nil?
        return dup if ndim.zero? || size.zero?

        amount = shifts.reduce(0, :+) % size
        indices = Array.new(size) { |i| (i - amount) % size }
        result = take(indices)
        return ndim == 1 ? result : result.reshape(*shape)
      end

      axes = Array(axis).map { |dim| check_axis(dim) }
      if axes.length != shifts.length && axes.length != 1 && shifts.length != 1
        raise ArgumentError, "shifts and axes must have matching lengths or length one"
      end
      return dup if size.zero? || axes.empty? || shifts.empty?

      amounts = Hash.new(0)
      [axes.length, shifts.length].max.times do |i|
        amounts[axes[i % axes.length]] += shifts[i % shifts.length]
      end
      result = self
      amounts.each do |dim, amount|
        length = shape[dim]
        amount %= length
        next if amount.zero?

        indices = Array.new(length) { |i| (i - amount) % length }
        result = result.take(indices, axis: dim)
      end
      result.equal?(self) ? dup : result
    end

    # Pick from broadcast choices using this array of integer indices.
    def choose(choices, mode: :raise)
      unless choices.is_a?(Array) && !choices.empty?
        raise ArgumentError, "choices must be a nonempty array"
      end

      dimensions, positions = normalized_indices(self, choices.length, mode)
      if positions.empty?
        values = choices.map { |choice| NArray.cast(choice) }
        result_shape = NArray.send(:broadcast_dimensions, [self] + values)
        return NArray.array_type(values).new(*result_shape)
      end

      indices = int64_with_shape(positions, dimensions)
      masks = choices.each_index.map { |i| indices.eq(i) }
      NArray.select(masks, choices, default: choices.first)
    end

    # Pick the first true choice at each position after broadcasting all inputs.
    def self.select(conditions, choices, default: 0)
      unless conditions.is_a?(Array) && choices.is_a?(Array) &&
             !conditions.empty? && conditions.length == choices.length
        raise ArgumentError, "provide a matching nonempty array of conditions and choices"
      end

      masks = conditions.map do |condition|
        case condition
        when true then Bit.cast(1)
        when false then Bit.cast(0)
        else Bit.cast(condition)
        end
      end
      values = choices.map { |choice| NArray.cast(choice) }
      fallback = NArray.cast(default)
      dtype = self == NArray ? NArray.array_type(values + [fallback]) : self
      dimensions = broadcast_dimensions(masks + values + [fallback])
      if dimensions.empty?
        first = masks.index { |mask| mask.count_true > 0 }
        return dtype.cast((first ? values[first] : fallback).extract)
      end

      output = dtype.new(*dimensions)
      return output if output.size.zero?

      output.store(fallback)
      masks.zip(values).reverse_each do |mask, value|
        expanded = Bit.new(*dimensions).store(mask)
        next if expanded.count_true.zero?

        if value.ndim.zero?
          output[expanded] = value.extract
        else
          source = dtype.new(*dimensions).store(value)
          output[expanded] = source[expanded]
        end
      end
      output
    end

    # Find the left or right insertion point in an ascending vector.
    def searchsorted(values, side: :left, sorter: nil)
      raise DimensionError, "searchsorted requires a one-dimensional array" unless ndim == 1
      raise ArgumentError, "side must be :left or :right" unless [:left, :right].include?(side)

      if sorter
        permutation = NArray.cast(sorter)
        order = permutation.to_a
        unless permutation.shape == [size] && order.uniq.size == size &&
               order.all? { |i| i.is_a?(Integer) && i >= 0 && i < size }
          raise ArgumentError, "sorter must be a permutation of all indices"
        end
        ordered = order.empty? ? [] : self[order].to_a
      else
        ordered = to_a
      end

      queries = NArray.cast(values)
      return Int64.new(*queries.shape) if queries.size.zero?

      positions = queries.flatten.to_a.map do |value|
        insertion_index(ordered, value, side == :right)
      end
      return positions.first if queries.ndim.zero?

      int64_with_shape(positions, queries.shape)
    end

    # Return a shuffled copy along the given axis.
    def shuffle(axis: 0, random: Random)
      axis = check_axis(axis)
      order = (0...shape[axis]).to_a.shuffle(random: random)
      take(order, axis: axis)
    end

    # Shuffle entries or slices in place and return self.
    def shuffle!(axis: 0, random: Random)
      store(shuffle(axis: axis, random: random))
      self
    end

    # Partially sort each slice so the requested positions have their sorted values.
    def partition(kth, axis: -1)
      source = axis.nil? ? flat_index_view : self
      dim = source.send(:check_axis, axis.nil? ? 0 : axis)
      length = source.shape[dim]
      positions_shape, positions = normalized_indices(kth, length, :raise)
      raise ArgumentError, "kth must be a scalar or vector" if positions_shape.length > 1
      return source.dup if source.size.zero? || positions.empty?

      tail = source.ndim - 1
      ordered = dim == tail ? source : source.swapaxes(dim, tail)
      rows = ordered.reshape(ordered.size / length, length)
      positions = positions.sort.uniq
      rows.shape[0].times do |i|
        row = rows[i, true]
        entries = row.to_a
        order = entries.each_index.to_a
        partition_entries!(order, positions) do |left, right|
          numpy_order(entries[left], entries[right])
        end
        rows[i, true] = row.take(order)
      end
      result = rows.reshape(*ordered.shape)
      dim == tail ? result : result.swapaxes(dim, tail)
    end

    # Return sorted distinct values and optional first indices, inverse, and counts.
    def unique(return_index: false, return_inverse: false, return_counts: false, equal_nan: true)
      entries = flat_index_view.to_a
      order = entries.each_index.sort do |left, right|
        comparison = numpy_order(entries[left], entries[right])
        comparison.zero? ? left <=> right : comparison
      end
      first_indices = []
      inverse = Array.new(entries.length) if return_inverse
      counts = [] if return_counts

      order.each do |index|
        value = entries[index]
        if first_indices.empty? || !same_unique_value?(entries[first_indices.last], value, equal_nan)
          first_indices << index
          counts << 0 if return_counts
        end
        inverse[index] = first_indices.length - 1 if return_inverse
        counts[-1] += 1 if return_counts
      end

      result = take(first_indices)
      return result unless return_index || return_inverse || return_counts

      outputs = [result]
      outputs << Int64.cast(first_indices) if return_index
      outputs << int64_with_shape(inverse, shape) if return_inverse
      outputs << Int64.cast(counts) if return_counts
      outputs
    end

    # Return the sorted flattened intersection, optionally with first indices.
    def intersect1d(other, return_indices: false)
      other = NArray.cast(other)
      dtype = NArray.array_type([self, other])
      first, first_indices = dtype.cast(self).unique(return_index: true)
      second, second_indices = dtype.cast(other).unique(return_index: true)
      left = first.to_a
      right = second.to_a
      matches = []
      right_matches = [] if return_indices
      i = j = 0
      while i < left.size && j < right.size
        order = numpy_order(left[i], right[j])
        if order < 0
          i += 1
        elsif order > 0
          j += 1
        else
          unless numpy_nan?(left[i])
            matches << i
            right_matches << j if return_indices
          end
          i += 1
          j += 1
        end
      end

      result = first.take(matches)
      return result unless return_indices

      [result, first_indices.take(matches), second_indices.take(right_matches)]
    end

    def self.intersect1d(left, right, return_indices: false)
      cast(left).intersect1d(right, return_indices: return_indices)
    end

    # Pad each axis using a scalar width, a shared pair, or one pair per axis.
    def pad(width, mode: :constant, constant_values: 0)
      widths = padding_pairs(width)
      unless widths.flatten.all? { |length| length.is_a?(Integer) && length >= 0 }
        raise ArgumentError, "padding widths must be nonnegative integers"
      end
      unless [:constant, :edge, :wrap, :reflect, :symmetric].include?(mode)
        raise ArgumentError, "unknown padding mode #{mode.inspect}"
      end

      lengths = shape
      padded_shape = lengths.each_with_index.map do |length, axis|
        before, after = widths[axis]
        length + before + after
      end
      return dup if padded_shape == lengths

      if mode == :constant
        output = self.class.new(*padded_shape)
        constants = padding_pairs(constant_values)
        return output if output.size.zero?

        output.allocate
        if size > 0
          inner = lengths.each_with_index.map do |length, axis|
            first = widths[axis][0]
            first...first + length
          end
          output[*inner] = self
        end
        widths.each_with_index do |(before, after), axis|
          refs = Array.new(ndim, true)
          if before > 0
            refs[axis] = 0...before
            output[*refs] = constants[axis][0]
          end
          if after > 0
            refs[axis] = before + lengths[axis]...padded_shape[axis]
            output[*refs] = constants[axis][1]
          end
        end
        return output
      end

      output = self
      widths.each_with_index do |(before, after), axis|
        next if before.zero? && after.zero?

        length = lengths[axis]
        raise ShapeError, "cannot extend an empty axis in #{mode} mode" if length.zero?

        indices = (-before...length + after).map do |i|
          case mode
          when :edge
            [[i, 0].max, length - 1].min
          when :wrap
            i % length
          when :reflect
            if length == 1
              0
            else
              period = 2 * (length - 1)
              folded = i % period
              folded < length ? folded : period - folded
            end
          when :symmetric
            period = 2 * length
            folded = i % period
            folded < length ? folded : period - folded - 1
          end
        end
        output = output.take(indices, axis: axis)
      end
      output
    end

    # Interpolate the readings at this array's coordinates.
    def interp(points, readings, left: nil, right: nil, period: nil)
      points = DFloat.cast(points)
      data = NArray.cast(readings)
      if points.ndim != 1 || data.ndim != 1 || points.size.zero? || points.size != data.size
        raise ShapeError, "points and readings must be equally sized nonempty vectors"
      end

      dtype = [SComplex, DComplex].include?(data.class) ? DComplex : DFloat
      xp = points.to_a
      fp = dtype.cast(data).to_a
      raise ArgumentError, "sample points must be finite" unless xp.all?(&:finite?)

      if period.nil?
        unless xp.each_cons(2).all? { |a, b| a < b }
          raise ArgumentError, "sample points must be strictly increasing"
        end
      else
        period = Float(period).abs
        raise ArgumentError, "period must be finite and nonzero" if !period.finite? || period.zero?

        order = xp.each_index.sort_by { |i| [xp[i] % period, i] }
        xp = order.map { |i| xp[i] % period }
        fp = order.map { |i| fp[i] }
        xp = [xp.last - period, *xp, xp.first + period]
        fp = [fp.last, *fp, fp.first]
      end

      return dtype.new(*shape) if size.zero?

      queries = DFloat.cast(self).flatten.to_a
      values = queries.map do |coordinate|
        if coordinate.nan? || (!period.nil? && !coordinate.finite?)
          next dtype == DComplex ? Complex(Float::NAN, 0) : Float::NAN
        end

        coordinate %= period if period
        if coordinate < xp.first
          left.nil? ? fp.first : left
        elsif coordinate > xp.last
          right.nil? ? fp.last : right
        else
          i = insertion_index(xp, coordinate, true) - 1
          next fp[i] if coordinate == xp[i]

          weight = (coordinate - xp[i]) / (xp[i + 1] - xp[i])
          (1 - weight) * fp[i] + weight * fp[i + 1]
        end
      end

      result = dtype.cast(values)
      return result[0] if ndim.zero?

      ndim == 1 ? result : result.reshape(*shape)
    end

    def self.interp(x, points, readings, left: nil, right: nil, period: nil)
      cast(x).interp(points, readings, left: left, right: right, period: period)
    end

    private

    def self.broadcast_dimensions(arrays)
      dims = []
      arrays.each do |array|
        array.shape.reverse_each.with_index do |length, i|
          present = dims[i] || 1
          if present == 1
            dims[i] = length
          elsif length != 1 && length != present
            raise ShapeError, "array shapes cannot be broadcast together"
          end
        end
      end
      dims.reverse
    end
    private_class_method :broadcast_dimensions

    def insertion_index(sorted, value, right)
      lower = 0
      upper = sorted.length
      while lower < upper
        middle = (lower + upper) / 2
        order = numpy_order(sorted[middle], value)
        if order < 0 || (order == 0 && right)
          lower = middle + 1
        else
          upper = middle
        end
      end
      lower
    end

    def numpy_order(left, right)
      if left.is_a?(Complex) || right.is_a?(Complex)
        left, right = Complex(left), Complex(right)
        left_rank = (numpy_nan?(left.real) ? 2 : 0) + (numpy_nan?(left.imag) ? 1 : 0)
        right_rank = (numpy_nan?(right.real) ? 2 : 0) + (numpy_nan?(right.imag) ? 1 : 0)
        return left_rank <=> right_rank unless left_rank == right_rank

        order = numpy_order(left.real, right.real)
        return order.zero? ? numpy_order(left.imag, right.imag) : order
      end

      if numpy_nan?(left)
        return numpy_nan?(right) ? 0 : 1
      elsif numpy_nan?(right)
        return -1
      end

      (left <=> right) || raise(ArgumentError, "values cannot be ordered")
    end

    def numpy_nan?(value)
      if value.is_a?(Complex)
        numpy_nan?(value.real) || numpy_nan?(value.imag)
      else
        value.respond_to?(:nan?) && value.nan?
      end
    end

    def partition_entries!(values, positions)
      start = 0
      positions.each do |position|
        left, right = start, values.length - 1
        while left < right
          pivot = values[(left + right) / 2]
          lower = i = left
          upper = right
          while i <= upper
            order = yield(values[i], pivot)
            if order < 0
              values[i], values[lower] = values[lower], values[i]
              i += 1
              lower += 1
            elsif order > 0
              values[i], values[upper] = values[upper], values[i]
              upper -= 1
            else
              i += 1
            end
          end
          if position < lower
            right = lower - 1
          elsif position > upper
            left = upper + 1
          else
            break
          end
        end
        start = position + 1
      end
    end

    def same_unique_value?(previous, value, equal_nan)
      if numpy_nan?(previous) || numpy_nan?(value)
        equal_nan && numpy_nan?(previous) && numpy_nan?(value)
      else
        numpy_order(previous, value).zero?
      end
    end

    def int64_with_shape(values, dimensions)
      return Int64.cast(values.first) if dimensions.empty?
      return Int64.new(*dimensions) if values.empty?

      result = Int64.cast(values)
      dimensions.length == 1 ? result : result.reshape(*dimensions)
    end

    def padding_pairs(spec)
      items = spec.is_a?(Array) ? spec : [spec]
      if items.all? { |item| !item.is_a?(Array) }
        items = [items]
      end
      items = Array.new(ndim, items.first) if items.length == 1
      unless items.length == ndim && items.all? { |item| item.is_a?(Array) && [1, 2].include?(item.length) }
        raise ArgumentError, "padding requires a scalar, a pair, or one pair per axis"
      end

      items.map { |item| [item.first, item.last] }
    end

    def flat_index_view
      return expand_dims(0) if ndim.zero?
      return self.class.new(0) if size.zero?

      flatten
    end

    def normalized_indices(indices, length, mode)
      unless [:raise, :wrap, :clip].include?(mode)
        raise ArgumentError, "mode must be :raise, :wrap, or :clip"
      end

      array = NArray.cast(indices)
      positions = array.size.zero? ? [] : array.flatten.to_a
      positions.map! do |index|
        raise TypeError, "indices must be integers" unless index.is_a?(Integer)
        raise IndexError, "cannot index an empty axis" if length.zero?

        case mode
        when :wrap
          index % length
        when :clip
          [[index, 0].max, length - 1].min
        else
          if index < -length || index >= length
            raise IndexError, "index #{index} is out of bounds for length #{length}"
          end
          index < 0 ? index + length : index
        end
      end
      [array.shape, positions]
    end
  end

  class Bit
    alias_method :logical_and, :&
    alias_method :logical_or, :|
    alias_method :logical_not, :~
  end
end
