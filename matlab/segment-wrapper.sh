#!/usr/bin/env bash

# This is a wrapper to run the matlab script segment.m
_project="/Users/anto/projects/3Dprinting/mri2print" # root directory of this project

_matlab="/Applications/MATLAB_R2017a.app/bin/matlab"

if [ ! -e "$_matlab" ]; then
	echo "Error: $_matlab not found"
	exit 1
fi

_rawdata="$_project/rawdata"
_subject="$1"
_subject_dir="$_rawdata/sub-$_subject"

if [ ! -d  "$_subject_dir" ]; then
	echo "Error: $_subject_dir not found"
	exit 1
fi

_derivatives="$_project/derivatives"
if [ ! -d  "$_derivatives" ]; then
	mkdir -p "$_derivatives"
fi
_script_derivatives="$_derivatives/matlab"
if [ ! -d  "$_script_derivatives" ]; then
	mkdir -p "$_script_derivatives"
fi
_subject_derivatives="$_script_derivatives/sub-${_subject}"
if [ ! -d  "$_subject_derivatives" ]; then
	mkdir -p "$_subject_derivatives"
fi

_t1w="$_subject_dir/sub-${_subject}_desc-t1w.nii"
if [ ! -e "$_t1w" ]; then
	echo "Error: $_t1w not found"
	exit 1
fi

cd $(dirname $0)
#$_matlab -nodisplay -nojvm -r "try segment('xavier', '/Users/anto/projects/3Dprinting/mri2print/derivatives/matlab/sub-xavier');catch;end;exit"
#$_matlab -nodisplay -nojvm -r "segment('/Users/anto/projects/3Dprinting/mri2print/sourcedata/sub-xavier/sub-xavier_desc-T1w.nii', '/Users/anto/projects/3Dprinting/mri2print/derivatives/matlab/sub-xavier');exit"
$_matlab -nodisplay -nojvm -r "segment('$_project', '$_subject');exit"

exit 0
