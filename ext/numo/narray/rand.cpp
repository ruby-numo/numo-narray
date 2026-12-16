#include "ruby.h"
#include "numo/narray.h"
#include "SFMT.h"

static VALUE
nary_s_srand(int argc, VALUE *argv, VALUE)
{
    VALUE vseed;
    const int count = rb_scan_args(argc, argv, "01", &vseed);
    const uint32_t seed = count == 0 ? rb_genrand_int32() : static_cast<uint32_t>(NUM2UINT64(vseed));
    init_gen_rand(seed);

    return Qnil;
}

void
Init_nary_rand(void) {
    rb_define_singleton_method(cNArray, "srand", nary_s_srand, -1);
    init_gen_rand(0);
}
