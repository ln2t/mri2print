#!/usr/bin/env bash

# this script generate a text file with all the qsub jobs. The output can be sourced to launch all the jobs in parallel.

#_project="/Users/anto/projects/Emilie"  # local
_project="/work/arovai/projects/mri2print"  # hydra

_rawdata="$_project/rawdata"
_raw_participants="$_rawdata/participants.tsv"

if [ ! -e "$_raw_participants" ]; then
	echo "Error: $_raw_participants not found. Abording."
	exit 1
fi

_hydra_code="$_project/code/hydra"
_job_template="$_hydra_code/job_template.sh"

if [ ! -e "$_job_template" ]; then
	echo "Error: $_job_template not found. Abording."
	exit 1
fi

_job_batch="$_hydra_code/job_batches_to_source.txt"

if [ -e "$_job_batch" ]; then
	rm "$_job_batch"
fi

_job_nim_dir="$_hydra_code/jobs"

if [ ! -d "$_job_nim_dir" ]; then
	mkdir -p "$_job_nim_dir"
fi

while IFS= read -r "_line"
do
	_id=$(echo "$_line" | cut -f "1")
	_num_id=$(echo "$_id" | sed 's/sub-//g')
	_job_num="$_job_nim_dir/job${_num_id}.sh"
	cat "$_job_template" | sed "s/SUBJECT_NUMBER_ID/$_num_id/g" > "$_job_num"
	chmod a+x "$_job_num"
	echo "qsub $_job_num" >> "$_job_batch"
done < <(tail -n "+2" "${_raw_participants}")

echo "Finished generating jobs. Batch file is written; to run all job, launch"
echo "source $_job_batch"
