#!/usr/bin/env bash

# This script sends other scripts from local to hydra

_project_folder="/Users/anto/projects/3Dprinting/mri2print" # local
_target="arovai@hydra.hpc.ulb.be:/work/arovai/projects/mri2print"
_rsync_options="--itemize-changes --delete --times --recursive"

_custom_rsync()
{
	local _source="$1"
	local _target="$2"
	if [ ! -e "$_source" ]; then
		echo "ERROR: $_source not found, abording"
		exit 1
	fi
	echo "Now sending $_source to $_target ..."
	rsync $_rsync_options "$_source" "$_target"
}

# job_template.sh

_custom_rsync "$_project_folder/code/hydra/job_template.sh" "$_target/code/hydra/job_template.sh"

# qsub_batch_generator.sh

_custom_rsync "$_project_folder/code/hydra/qsub_batch_generator.sh" "$_target/code/hydra/qsub_batch_generator.sh"

# freesurfer/reconall/wrapper.sh

_custom_rsync "$_project_folder/code/freesurfer/reconall/wrapper.sh" "$_target/code/freesurfer/reconall/wrapper.sh"
