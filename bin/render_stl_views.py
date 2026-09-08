#!/usr/bin/env python3
"""Render sagittal/coronal/axial PNG views from an STL mesh.

The generated PNG files include an on-image label with cortex and subcortex
Taubin smoothing parameters (lambda, tau, iterations).
"""

from __future__ import annotations

import argparse
import gzip
from pathlib import Path
from typing import Dict, List, Tuple

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt
import numpy as np
from mpl_toolkits.mplot3d.art3d import Poly3DCollection


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Render STL previews")
    parser.add_argument("--input", required=True, help="Input STL or STL.GZ file")
    parser.add_argument("--output-prefix", required=True, help="Output prefix for PNG files")

    parser.add_argument("--cortex-lambda", required=True)
    parser.add_argument("--cortex-tau", required=True)
    parser.add_argument("--cortex-iterations", required=True)

    parser.add_argument("--subcortex-lambda", required=True)
    parser.add_argument("--subcortex-tau", required=True)
    parser.add_argument("--subcortex-iterations", required=True)

    return parser.parse_args()


def load_stl_bytes(path: Path) -> bytes:
    if path.suffix == ".gz":
        with gzip.open(path, "rb") as f:
            return f.read()
    return path.read_bytes()


def parse_binary_stl(data: bytes) -> np.ndarray:
    if len(data) < 84:
        raise ValueError("STL file too short")

    n_triangles = int(np.frombuffer(data[80:84], dtype="<u4")[0])
    expected_size = 84 + n_triangles * 50

    if expected_size != len(data):
        raise ValueError("Not a binary STL payload")

    dtype = np.dtype(
        [
            ("normal", "<f4", (3,)),
            ("v1", "<f4", (3,)),
            ("v2", "<f4", (3,)),
            ("v3", "<f4", (3,)),
            ("attr", "<u2"),
        ]
    )

    tris = np.frombuffer(data, dtype=dtype, offset=84, count=n_triangles)
    return np.stack([tris["v1"], tris["v2"], tris["v3"]], axis=1)


def parse_ascii_stl(data: bytes) -> np.ndarray:
    vertices: List[Tuple[float, float, float]] = []

    for line in data.decode("utf-8", errors="ignore").splitlines():
        stripped = line.strip()
        if stripped.startswith("vertex"):
            parts = stripped.split()
            if len(parts) >= 4:
                vertices.append((float(parts[1]), float(parts[2]), float(parts[3])))

    if len(vertices) < 3 or len(vertices) % 3 != 0:
        raise ValueError("Invalid ASCII STL content")

    arr = np.asarray(vertices, dtype=np.float32)
    return arr.reshape((-1, 3, 3))


def load_stl_triangles(path: Path) -> np.ndarray:
    data = load_stl_bytes(path)

    try:
        return parse_binary_stl(data)
    except ValueError:
        return parse_ascii_stl(data)


def make_label(args: argparse.Namespace) -> str:
    return (
        f"Cortex: lambda={args.cortex_lambda}, tau={args.cortex_tau}, iterations={args.cortex_iterations}\n"
        f"Subcortex: lambda={args.subcortex_lambda}, tau={args.subcortex_tau}, iterations={args.subcortex_iterations}"
    )


def setup_axes(ax: plt.Axes, tris: np.ndarray, view: Dict[str, float]) -> None:
    poly = Poly3DCollection(
        tris,
        linewidths=0.02,
        edgecolors=(0.15, 0.15, 0.15, 0.25),
        facecolors=(0.82, 0.84, 0.88, 1.0),
        alpha=1.0,
    )
    ax.add_collection3d(poly)

    xyz = tris.reshape((-1, 3))
    mins = xyz.min(axis=0)
    maxs = xyz.max(axis=0)

    center = (mins + maxs) / 2.0
    radius = float(np.max(maxs - mins) / 2.0)
    if radius <= 0:
        radius = 1.0

    ax.set_xlim(center[0] - radius, center[0] + radius)
    ax.set_ylim(center[1] - radius, center[1] + radius)
    ax.set_zlim(center[2] - radius, center[2] + radius)

    ax.set_box_aspect((1, 1, 1))
    ax.set_axis_off()
    ax.view_init(elev=view["elev"], azim=view["azim"])



def render_view(tris: np.ndarray, output_file: Path, view: Dict[str, float], label: str) -> None:
    fig = plt.figure(figsize=(8, 8), dpi=200)
    ax = fig.add_subplot(111, projection="3d")

    fig.patch.set_facecolor("white")
    ax.set_facecolor("white")

    setup_axes(ax, tris, view)

    fig.text(
        0.02,
        0.02,
        label,
        fontsize=10,
        family="DejaVu Sans",
        color="#1f2937",
        bbox={"boxstyle": "round,pad=0.45", "facecolor": "white", "edgecolor": "#d1d5db", "alpha": 0.92},
    )

    fig.subplots_adjust(left=0.0, right=1.0, top=1.0, bottom=0.0)
    fig.savefig(output_file, format="png", dpi=200)
    plt.close(fig)



def main() -> None:
    args = parse_args()
    input_path = Path(args.input)
    output_prefix = Path(args.output_prefix)

    tris = load_stl_triangles(input_path)
    label = make_label(args)

    # Approximate anatomical views with fixed camera orientation.
    views = {
        "sagittal": {"elev": 0.0, "azim": 0.0},
        "coronal": {"elev": 0.0, "azim": 90.0},
        "axial": {"elev": 90.0, "azim": 0.0},
    }

    for name, view in views.items():
        out_file = Path(f"{output_prefix}_{name}.png")
        render_view(tris, out_file, view, label)


if __name__ == "__main__":
    main()
