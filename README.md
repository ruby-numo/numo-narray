# Numo::NArray
[![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/ruby-numo/numo-narray/HEAD?filepath=100-narray-exercises.ipynb)
[![Build Status](https://github.com/ruby-numo/numo-narray/workflows/build/badge.svg)](https://github.com/ruby-numo/numo-narray/actions)

[GitHub](https://github.com/ruby-numo/numo-narray)
 | [RubyGems](https://rubygems.org/gems/numo-narray)

Numo::NArray is an Numerical N-dimensional Array class
for fast processing and easy manipulation of multi-dimensional numerical data,
similar to numpy.ndarray.
This project is the successor to [Ruby/NArray](http://masa16.github.io/narray/).

## Documentation

All documents are primitive.

* [Numo::NArray API Doc](http://ruby-numo.github.io/numo-narray/yard/index.html)
* [Numo::NArray vs numpy](https://github.com/ruby-numo/numo-narray/wiki/Numo-vs-numpy)
* [Numo::NArray vs ndarray](https://github.com/ruby-numo/numo-narray/wiki/Numo-vs-ndarray)
* [Numo::NArray Overview](https://github.com/ruby-numo/numo-narray/wiki/Numo::NArray-Overview-(Japanese)) (in Japanese)

## Related Projects

* [Numo::Linalg](https://github.com/ruby-numo/numo-linalg) - Linear Algebra library with [LAPACK](http://www.netlib.org/lapack/).
* [Numo::GSL](https://github.com/ruby-numo/numo-gsl) - Ruby interface for [GSL (GNU Scientific Library)](http://www.gnu.org/software/gsl/).
* [Numo::FFTW](https://github.com/ruby-numo/numo-fftw) - Ruby/Numo interface to [FFTW (A Discrete Fourier Transform library](http://www.fftw.org/).
* [Numo::FFTE](https://github.com/ruby-numo/numo-ffte) - Ruby interface for [FFTE (A Fast Fourier Transform library with radix-2,3,5)](http://www.ffte.jp/).
* [Numo::Gnuplot](https://github.com/ruby-numo/numo-gnuplot) - Simple and easy-to-use Gnuplot interface.

## Installation

### Requirement

Ruby ver 2.2 and later.

### Ubuntu, Debian, Bash on Windows

```shell
apt install -y git ruby gcc ruby-dev rake make
gem install specific_install
gem specific_install https://github.com/ruby-numo/numo-narray.git
```

## Quick start

An example

```ruby
[1] pry(main)> require "numo/narray"
=> true
[2] pry(main)> a = Numo::DFloat.new(3,5).seq
=> Numo::DFloat#shape=[3,5]
[[0, 1, 2, 3, 4],
 [5, 6, 7, 8, 9],
 [10, 11, 12, 13, 14]]
[3] pry(main)> a.shape
=> [3, 5]
[4] pry(main)> a.ndim
=> 2
[5] pry(main)> a.class
=> Numo::DFloat
[6] pry(main)> a.size
=> 15
```

For more examples, check out the **narray version of 100 numpy exercises**.
  - [Wiki version](https://github.com/ruby-numo/numo-narray/wiki/100-narray-exercises) of the 100 exercises
  - [Reproducible version](https://mybinder.org/v2/gh/ruby-numo/numo-narray/HEAD?filepath=100-narray-exercises.ipynb) of the 100 exercises (With this, you can try narray without creating an environment locally.)

### Special values in `Numo::DFloat`

`Numo::DFloat` provides Ruby `Float` constants for signed infinities and
quiet NaNs with distinct IEEE 754 binary64 payloads. You can use them when
constructing an array or assigning an entry.

| Meaning | `Numo::DFloat` constant | Binary64 encoding |
| --- | --- | --- |
| Positive infinity | `POSITIVE_INFINITY` | `0x7ff0000000000000` |
| Negative infinity | `NEGATIVE_INFINITY` | `0xfff0000000000000` |
| Generic NaN | `NAN` | `0x7ff8000000000000` |
| Not available | `NOT_AVAILABLE` | `0x7ff8000000000001` |
| Not applicable | `NOT_APPLICABLE` | `0x7ff8000000000002` |
| Not initialized | `NOT_INITIALIZED` | `0x7ff8000000000003` |
| Not reported | `NOT_REPORTED` | `0x7ff8000000000004` |
| Invalid measurement | `INVALID_MEASUREMENT` | `0x7ff8000000000005` |
| Withheld | `WITHHELD` | `0x7ff8000000000006` |

```ruby
data = Numo::DFloat[12.5, Numo::DFloat::NOT_AVAILABLE]
data[0] = Numo::DFloat::WITHHELD
data.to_binary.unpack("Q*").map { |bits| "0x%016x" % bits }
# => ["0x7ff8000000000006", "0x7ff8000000000001"]
```

All seven NaN values satisfy `nan?` when read as scalars. Use the binary64
encoding to distinguish them. Arithmetic and conversion to other formats can
change or discard NaN payloads.

The [RDoc guide](doc/dfloat_special_values.rdoc) covers binary round trips and
reason-specific selection. Try the examples from the project root after compiling
the extension.

```shell
bundle exec ruby -Ilib examples/dfloat_special_values.rb
bundle exec ruby -Ilib examples/dfloat_selection.rb
```

The [missing-value plan](doc/dfloat_missing_values_plan.rdoc) describes proposed
selection, interpolation, and window reduction behavior.

## Development

### Build

```shell
git clone https://github.com/ruby-numo/numo-narray
cd numo-narray
bundle install
bundle exec rake compile
```

### Run tests

```shell
bundle exec rake test
```

The Ractor tests use `Ractor#value` on Ruby 4 and fall back to `Ractor#take`
on Ruby 3. They check that mutable arrays are copied, shareable frozen arrays
keep their identity, and parallel computations return equal results.

Tips: You may run tests defined in a specified line as:

```shell
bundle exec ruby test/bit_test.rb --location 27
```
