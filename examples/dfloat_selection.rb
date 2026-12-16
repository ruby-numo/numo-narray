require "numo/narray"

times = Numo::Int64[0, 5, 10, 15, 20, 25, 30]
readings = Numo::DFloat[
  12.0,
  Numo::DFloat::NOT_AVAILABLE,
  Numo::DFloat::POSITIVE_INFINITY,
  18.0,
  Numo::DFloat::WITHHELD,
  Numo::DFloat::NOT_REPORTED,
  Numo::DFloat::NAN,
]

words = Numo::UInt64.from_binary(readings.to_binary, readings.shape)
sampling_gaps = words.eq(0x7ff8000000000001) | words.eq(0x7ff8000000000004)
kept = (~sampling_gaps).where

puts "Timestamps after omitting unavailable and unreported readings"
p times[kept].to_a
puts "Retained encodings, including withheld and generic NaN"
p readings[kept].to_binary.unpack("Q*").map { |word| "0x%016x" % word }

finite_at_least_15 = (readings.isfinite & readings.ge(15)).where
puts "Timestamps and readings for finite values of at least 15"
p times[finite_at_least_15].to_a
p readings[finite_at_least_15].to_a
