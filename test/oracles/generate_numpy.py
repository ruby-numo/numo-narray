"""Regenerate the test fixtures with Python and NumPy."""

import json
import struct
from pathlib import Path

import numpy as np


def result(values):
    array = np.asarray(values)
    return {"shape": list(array.shape), "values": array.tolist()}


matrix = np.arange(6).reshape(2, 3)
singleton_axes = matrix.reshape(1, 2, 1, 3)
put_values = matrix.copy()
np.put(put_values, [0, -1, 2, 2], [50, 70, 90])
put_transposed = matrix.copy()
np.put(put_transposed.T, [-5, 2, 20], [80, 90], mode="clip")

a = [1.0, np.nan, 3.0]
b = [np.nan, 2.0, 4.0]
choose_index = [[2], [0]]
choices = [10, [20, 21, 22], [30, 31, 32]]
unique_values = [[4, 1, 4], [2, 1, 2]]
distinct, first, inverse, counts = np.unique(
    unique_values, return_index=True, return_inverse=True, return_counts=True
)
intersection, index_a, index_b = np.intersect1d(
    [[4, 1], [2, 1]], [3, 4, 1, 4], return_indices=True
)
partitioned = np.partition([[5, 1, 3, 2, 4], [7, 3, 6, 9, 1]], [1, 3], axis=1)
sorted_values = [1, 3, 3, 6, np.nan]
queries = [[0, 3, 8], [1, 6, np.nan]]
grid_x, grid_y, grid_z = np.meshgrid([1, 3], [2, 4, 6], [7, 9], indexing="xy")
square_x, square_y = np.meshgrid([2, 4, 6], [2, 4, 6], indexing="xy")
histogram_values = [-1, 0, 0.5, 1, 2, 3, np.nan, np.inf]
hist_count, hist_edges = np.histogram(histogram_values, bins=[0, 1, 2, 3])
range_count, range_edges = np.histogram(histogram_values, bins=3, range=(0, 3))
shuffled = np.random.default_rng(12).permutation(matrix, axis=1)
sortable = np.array([[6, 2, 9], [1, -4, 3]])
shaped_indices = [[5, -6], [4, 4]]
written = matrix.copy()
written.ravel()[shaped_indices] = [[50, 60], [70, 80]]
cube_view = np.arange(24).reshape(2, 3, 4).transpose(1, 0, 2)[:, ::-1, :]

# First six words for seed 1234 from the reference SFMT-19937 output.
# https://raw.githubusercontent.com/MersenneTwister-Lab/SFMT/master/SFMT.19937.out.txt
sfmt_words = [3440181298, 1564997079, 1510669302, 2930277156, 1452439940, 3796268453]
sfmt_doubles = [(lo | (hi << 32)) / 2**64 for lo, hi in zip(sfmt_words[::2], sfmt_words[1::2])]
fixtures = {
    "shaped_index": result(np.take(matrix, shaped_indices)),
    "shaped_write": result(written),
    "sort_flat_native": result(np.sort(sortable, axis=None).reshape(sortable.shape)),
    "sort_axis_native": result(np.sort(sortable, axis=0)),
    "reduce_transpose_native": result(cube_view.sum(axis=(0, 2), keepdims=True)),
    "floor_native": result(np.floor([-1.25, -0.0, 0.75, 2.0])),
    "binary_big_endian_complex": struct.pack(">dddd", 2.5, -3.25, -1.5, 6.0).hex(),
    "binary_packed_records": struct.pack(">idid", 7, 2.5, 9, -1.5).hex(),
    "sfmt_seed_1234": result(sfmt_doubles),
    "squeeze_all": result(np.squeeze(singleton_axes)),
    "squeeze_axes": result(np.squeeze(singleton_axes, axis=(-2,))),
    "squeeze_scalar": result(np.squeeze(np.full((1, 1), 7))),
    "squeeze_empty": result(np.squeeze(np.empty((2, 0, 1), dtype=int))),
    "squeeze_gather": result(np.squeeze(matrix[[1], :], axis=0)),
    "ravel_scalar": result(np.ravel(7)),
    "ravel_contiguous": result(np.ravel(matrix)),
    "ravel_transpose": result(np.ravel(matrix.T)),
    "ravel_strided": result(np.ravel(matrix[:, ::2])),
    "ravel_empty": result(np.ravel(np.empty((2, 0), dtype=int))),
    "take_flat": result(np.take(matrix, [-1, 1, 1])),
    "take_matrix_indices": result(np.take(matrix, [[2, 0], [1, 1]], axis=-1)),
    "take_scalar": result(np.take(matrix, 1, axis=1)),
    "take_scalar_input": result(np.take(7, 0, axis=0)),
    "take_wrap": result(np.take(matrix, [-4, 4], axis=1, mode="wrap")),
    "take_clip": result(np.take(matrix, [-4, 4], axis=1, mode="clip")),
    "take_empty": result(np.take(matrix, [], axis=1)),
    "take_empty_slices": result(np.take(np.empty((2, 0)), [1, 0], axis=0)),
    "put_repeated": result(put_values),
    "put_transposed": result(put_transposed),
    "compress_axis": result(np.compress([True, False], matrix, axis=1)),
    "compress_flat": result(np.compress([False, True, False, True], matrix)),
    "compress_empty": result(np.compress([False, False], matrix, axis=0)),
    "roll_flat": result(np.roll(matrix, 2)),
    "roll_axis": result(np.roll(matrix, -1, axis=0)),
    "roll_axes": result(np.roll(matrix, (1, -1), axis=(0, 1))),
    "roll_duplicate_axis": result(np.roll(matrix, (1, 1), axis=(1, 1))),
    "roll_empty": result(np.roll(np.empty((2, 0)), 1, axis=1)),
    "logical_and": result(np.logical_and([1, 0, 1], [0, 0, 1]).astype(int)),
    "logical_or": result(np.logical_or([1, 0, 1], [0, 0, 1]).astype(int)),
    "logical_not": result(np.logical_not([1, 0, 1]).astype(int)),
    "fmin": result(np.fmin(a, b)),
    "fmax": result(np.fmax(a, b)),
    "minimum_nan": result(np.isnan(np.minimum(a, b)).astype(int)),
    "maximum_nan": result(np.isnan(np.maximum(a, b)).astype(int)),
    "asarray": result(np.asarray([[1, 2], [3, 4]])),
    "percentile_axis": result(np.percentile(matrix, 25, axis=1)),
    "percentile_flat": result(np.percentile(matrix, 25)),
    "choose": result(np.choose(choose_index, choices)),
    "choose_wrap": result(np.choose([-1, 4, 2], [10, 20, 30], mode="wrap")),
    "choose_empty": result(np.choose(np.empty((2, 0), dtype=int), [10, 20])),
    "select": result(
        np.select(
            [np.asarray([[True], [False]]), np.asarray([False, True, False])],
            [[1, 2, 3], 8],
            default=-1,
        )
    ),
    "select_scalar": result(np.select([False, True], [1, 8], default=-1)),
    "searchsorted_left": result(np.searchsorted(sorted_values, queries)),
    "searchsorted_right": result(np.searchsorted(sorted_values, queries, side="right")),
    "searchsorted_order": result(np.searchsorted([5, 1, 4], [0, 4, 6], sorter=[1, 2, 0])),
    "partition_pivots": result(partitioned[:, [1, 3]]),
    "partition_sorted": result(np.sort(partitioned, axis=1)),
    "unique": result(distinct),
    "unique_first": result(first),
    "unique_inverse": result(inverse),
    "unique_counts": result(counts),
    "intersection": result(intersection),
    "intersection_indices_left": result(index_a),
    "intersection_indices_right": result(index_b),
    "pad_constant": result(np.pad(matrix, ((1, 1), (2, 1)), constant_values=((10, 20), (30, 40)))),
    "pad_edge": result(np.pad(matrix, ((1, 1), (2, 1)), mode="edge")),
    "pad_wrap": result(np.pad(matrix, ((1, 1), (2, 1)), mode="wrap")),
    "pad_reflect": result(np.pad(matrix, ((1, 1), (2, 1)), mode="reflect")),
    "pad_symmetric": result(np.pad(matrix, ((1, 1), (2, 1)), mode="symmetric")),
    "interp": result(np.interp([[-1, 0, 1], [3, 5, 7]], [0, 2, 5], [0, 6, 12], left=-10, right=20)),
    "interp_periodic": result(np.interp([-1, 1, 3, 5], [0, 2], [0, 10], period=4)),
    "interp_complex_real": result(np.interp([0, 1, 2], [0, 2], [1 + 2j, 5 + 6j]).real),
    "interp_complex_imag": result(np.interp([0, 1, 2], [0, 2], [1 + 2j, 5 + 6j]).imag),
    "meshgrid_x": result(grid_x),
    "meshgrid_y": result(grid_y),
    "meshgrid_z": result(grid_z),
    "meshgrid_square_x": result(square_x),
    "meshgrid_square_y": result(square_y),
    "histcount": result(hist_count),
    "histcount_edges": result(hist_edges),
    "histcount_range": result(range_count),
    "histcount_range_edges": result(range_edges),
    "histcount_infinite": result(np.histogram([-np.inf, 0, np.inf], bins=[-np.inf, 0, np.inf])[0]),
    "shuffle_slices": result(shuffled.T[np.argsort(shuffled[0])]),
    "flatten_dim": result(np.arange(24).reshape(2, -1)),
    "flatten_dim_empty": result(np.empty((2, 0, 3)).reshape(2, -1)),
    "zeros_like": result(np.zeros_like(matrix)),
    "ones_like": result(np.ones_like(matrix)),
    "marshal_bit_view": result(np.asarray([1, 0, 1, 1, 0, 1])[1:5]),
    "struct_record_size": result(np.dtype([("key", "i4"), ("value", "f8")]).itemsize),
}

reciprocal_trig = {
    "csc": (np.sin, False),
    "sec": (np.cos, False),
    "cot": (np.tan, False),
    "csch": (np.sinh, False),
    "sech": (np.cosh, False),
    "coth": (np.tanh, False),
    "acsc": (np.arcsin, True),
    "asec": (np.arccos, True),
    "acot": (np.arctan, True),
    "acsch": (np.arcsinh, True),
    "asech": (np.arccosh, True),
    "acoth": (np.arctanh, True),
}
with np.errstate(invalid="ignore", divide="ignore"):
    real = np.array([-2.0, -0.5, 0.5, 2.0])
    complex_values = np.array([1.25 + 0.5j, -0.75 + 0.8j])
    for name, (operation, inverse) in reciprocal_trig.items():
        real_result = operation(1 / real) if inverse else 1 / operation(real)
        complex_result = operation(1 / complex_values) if inverse else 1 / operation(complex_values)
        fixtures[f"math_{name}"] = {
            "real": [None if np.isnan(value) else float(value) for value in real_result],
            "complex": list(zip(complex_result.real.tolist(), complex_result.imag.tolist())),
        }

Path(__file__).with_name("numpy_expected.json").write_text(
    "{\n"
    + ",\n".join(
        f"  {json.dumps(name)}: {json.dumps(values, allow_nan=False)}"
        for name, values in fixtures.items()
    )
    + "\n}\n",
    encoding="utf-8",
)
