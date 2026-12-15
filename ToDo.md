Todo 12/15/2026

# Misc

- [x] copy to buffer if non-contiguous.gc

- [x] contract contiguous dimensions.gc

- [x] Transpose and flatten reduction axes. Verified multi-axis reductions on a transposed and reversed view against NumPy.

- [x] Shaped integer indices gather and assign flat positions in index shape.

- [x] Verify that multidimensional sort indices gather the sorted values, including axis-specific sorts.

- [x] specify Input/Overwrite array with OVERWRITE

- [x] accept int-array as index argument of aref.gc

- [x] convert binary from/to Stringgc

- [x] Complex#seq allows complex stepgc

- [x] Frozen array checks for data writes and in-place reshape

- [x] Marshal numeric arrays, RObject, and Bit views

- [x] Restore packed Struct allocation, literal casting, and Marshal round trips.

- [x] inspect Enumerable#step objectgc

- [x] contiguous checkgc

- [x] propagate_nan for min,max,sum,...gc

- [x] Parse keyword arguments with the Ruby API

- [x] use erbpp2gc

- [x] switch to TypedData.gc

- [x] how to get the element size value effectivelygc

- [x] introduce keyword :keepdims (keep dimension/axis) for reduce_dimension.gc

- [x] refactoring array.c: avoid using na_compose_t and na_ary_composition.gc

- [x] reshape!gc

- [x] flatten_dim

- [x] zeros_like and ones_like

- [x] Expose dtype math as class methods, including `Numo::DFloat.sin`.

- [x] Handle scalar and implicit contiguous views in layout checks.

- [x] Support source byte order in `store_binary` and preserve view storage.

- [x] Verify that old RObject buffers keep young elements alive. Ruby scans the existing write-barrier-unprotected TypedData buffers.

- [x] Keep `reduce` in the public `RNArray` layout for native extension compatibility.

- [x] Keep the public data and view layouts. Share element-stride logic across both.

- [x] Lock mutable floating-point backing buffers during native reads and synchronize writes through every view.

- [x] Release the GVL for large eligible unary real math with private outputs, including internally locked mutable inputs.

- [x] Use aligned numeric buffers for packed fields and alignment-safe scalar access and binary copying.

- [x] Add fiber-scoped diagnostic buffering through `Numo::NArray.with_buffering`.

- [x] Refresh SFMT seeding and synchronize its state while preserving the seeded stream.

- [x] Release the GVL in eligible unary real kernels.

- [x] Process interrupts between chunks of eligible unary real kernels.

- [x] Keep floating `floor` compatible with C99 and NumPy. Verify floating dtype, signed zero, infinity, and NaN.


# constants

- [x] NAN
- [x] INF
- [x] EPS


# Matlab method

- [x] logspace
- [x] meshgrid
- [x] rot90  
- [x] rad2deg
- [x] deg2rad
- [x] expm1
- [x] histcount


# from numpy

- [x] <<,>> 
- [x] swapaxis
- [x] squeeze
- [x] trace
- [x] ptp 
- [x] clip 
- [x] ravel
- [x] take
- [x] put
- [x] choose
- [x] select
- [x] partition
- [x] searchsorted
- [x] compress
- [x] pad (constant, edge, wrap, reflect, symmetric)
- [x] tile
- [x] copysign
- [x] bincount
- [x] unique (flattened values)
- [x] roll
- [x] repeat
- [x] logical_and/or/not on Bit
- [x] minimum,maximum
- [x] shuffle
- [x] interp
- [x] intersect1d
- [x] asarray
- [x] percentile (scalar percentiles)


# Math

- [x] csc,sec,cot
- [x] csch,sech,coth
- [x] acsc,asec,acot
- [x] acsch,asech,acoth
