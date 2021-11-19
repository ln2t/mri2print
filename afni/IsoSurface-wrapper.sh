#!/usr/bin/env bash

# This is a wrapper for the IsoSurface program from the AFNI tools

# Modify things in this section if necessary

_project="/Users/anto/projects/3Dprinting/mri2print" # root directory of this project
_V0="0.9" # lower bound for masking
_V1="1.1" # upper bound for masking
_KPB="0.1" # Taubin filter Pass-band frequency
_NITER="500" # Taubin filter iterations
_remesh_factor=".1" # Remeshing to reduce number of vertices

# Script

_subject="$1"
_type="$2"

if [ -z $(which "IsoSurface") ]; then
	echo "Error: IsoSurface command not found"
	exit 1
fi

_derivatives="$_project/derivatives"
if [ ! -d  "$_derivatives" ]; then
	mkdir -p "$_derivatives"
fi

_tissue="$_derivatives/matlab/sub-${_subject}/sub-${_subject}_desc-mask_label-${_type}.nii"

if [ ! -e  "$_tissue" ]; then
	echo "Error: $_tissue not found, are you sure $_type is a valid type? (choose from \"gm\", \"wm\", \"skin\", \"skull\" or \"csf\")"
	exit 1
fi

_script_derivatives="$_derivatives/afni"
if [ ! -d  "$_script_derivatives" ]; then
	mkdir -p "$_script_derivatives"
fi
_subject_derivatives="$_script_derivatives/sub-${_subject}/${_type}"
if [ ! -d  "$_subject_derivatives" ]; then
	mkdir -p "$_subject_derivatives"
fi

_output_prefix="$_subject_derivatives/sub-${_subject}_desc-$_type"

# IsoSurface -input "sub-xavier_desc-GM.nii" -isorange 0.3 2 -Tsmooth 0.1 500 -xform mask -o_stl "sub-xavier_desc-GMremesh2" -remesh 0.5

IsoSurface -input "$_tissue" -isorange "$_V0" "$_V1" -Tsmooth "$_KPB" "$_NITER" -xform "mask" -o_stl "$_output_prefix" -remesh "$_remesh_factor"

echo "Output written at ${_output_prefix}.stl"

exit 0
