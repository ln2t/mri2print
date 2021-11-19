#!/usr/bin/env bash

# This script takes output from the freesurfer reconall jobs and create a (candidate) 3D-printable .stl file
# Adapted from https://riojournal.com/articles.php?id=10398&instance_id=3395669

# Hardcoded stuff

_project="/Users/anto/projects/3Dprinting/mri2print"
_remote_project="arovai@hydra.hpc.ulb.be:/work/arovai/projects/mri2print"

# script

_subject="sub-$1"
_derivatives="$_project/derivatives/freesurfer/reconall/${_subject}"
_remote_derivatives="$_remote_project/derivatives/freesurfer/reconall/${_subject}"

_aseg_target="$_derivatives/mri/aseg.mgz"
_norm_target="$_derivatives/mri/norm.mgz"
_lh_target="$_derivatives/surf/lh.pial"
_rh_target="$_derivatives/surf/rh.pial"

_aseg_source="$_remote_derivatives/mri/aseg.mgz"
_norm_source="$_remote_derivatives/mri/norm.mgz"
_lh_source="$_remote_derivatives/surf/lh.pial"
_rh_source="$_remote_derivatives/surf/rh.pial"

mkdir -p "$_derivatives/mri"
mkdir -p "$_derivatives/surf"

_download_if_not_there()
{
	local _target=$1
	local _source=$2
	if [ ! -e  "$_target" ]; then
		echo "$_target is there yet, downloading"
		scp "$_source" "$_target"
	else
		echo "$_target is already there"
	fi
}

_download_if_not_there "$_aseg_target" "$_aseg_source"
_download_if_not_there "$_norm_target" "$_norm_source"
_download_if_not_there "$_lh_target" "$_lh_source"
_download_if_not_there "$_rh_target" "$_rh_source"

exit 0
