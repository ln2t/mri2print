#!/usr/bin/env bash

_project_folder="$HOME/projects/3Dprinting/mri2print"
_rawdata_folder="$_project_folder/rawdata"
_derivatives_folder="$_project_folder/derivatives"
_output_folder="$_derivatives_folder/freesurfer/reconall"

_optional_arg="$1"
_optional_id="sub-$_optional_arg"

_singularity_im="$HOME/singularities/freesurfer/fs6.simg"

if [ ! -d "$_rawdata_folder" ]; then
	echo "Error: $_rawdata_folder not found, abording"
	exit 1
fi

_participants="$_rawdata_folder/participants.tsv"

if [ ! -e "$_rawdata_folder" ]; then
	echo "Error: $_rawdata_folder not found, abording"
	exit 1
fi

_single_run()
{
	local _id="$1"
	local _anat="$_rawdata_folder/$_id/anat"
	local _t1w="$_anat/${_id}_desc-t1w.nii.gz"

	if [ ! -e "$_t1w" ]; then
		echo "Error: t1w for $_id not found at $_t1w, abording"
		exit 1
	fi

	if [ ! -d "$_output_folder" ]; then
		mkdir -p "$_output_folder"
	fi

	local _output_subject="$_output_folder/$_id"

	if [ -d "$_output_subject" ]; then
		rm -r "$_output_subject"
	fi

	_fs_logfile="/output/freesurfer_logfile.txt" # this is for the docker version

	echo "All set up for subject $_id, starting analysis... ($(date))"
	echo

#	singularity "run" \
#		-B "$_anat:/data" \
#		-B "$_output_folder:/output" \
#		"$_singularity_im" \
#		"recon-all" "-subjid" "$_id" "-sd" "/output" "-all" "-log" "$_fs_logfile" "-i" "/data/${_id}_desc-t1w.nii.gz" "-time" "-3T"
               recon-all "-subjid" "$_id" "-sd" "$_output_folder" "-all" "-i" "$_anat/${_id}_desc-t1w.nii.gz" "-time" "-3T"



	echo "Finished subject $_id ($(date))"
}

# Script

while IFS= read -r "_line"
do
	_id=$(echo "$_line" | cut -f "1" )
	if [ -z "$_optional_arg" ]; then
		_single_run "$_id"
	else
		if [ "$_optional_id" =  "$_id" ]; then
			_single_run "$_id"
		fi
	fi
done < <(tail -n "+2" "${_participants}")

if [ ! -d "$_derivatives_folder" ]; then
	mkdir -p "$_derivatives_folder"
fi
