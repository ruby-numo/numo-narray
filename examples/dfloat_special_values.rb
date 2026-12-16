require "numo/narray"

names = %i[
  POSITIVE_INFINITY NEGATIVE_INFINITY NAN NOT_AVAILABLE NOT_APPLICABLE
  NOT_INITIALIZED NOT_REPORTED INVALID_MEASUREMENT WITHHELD
]

values = Numo::DFloat.cast(names.map { |name| Numo::DFloat.const_get(name) })
restored = Numo::DFloat.from_binary(values.to_binary, values.shape)
encodings = restored.to_binary.unpack("Q*")

printf "%-20s  %-18s  %-5s  %s\n", "Constant", "Encoding", "NaN?", "Infinity sign"
names.each_with_index do |name, index|
  value = restored[index]
  printf "%-20s  0x%016x  %-5s  %s\n",
         name, encodings[index], value.nan?, value.infinite?.inspect
end
