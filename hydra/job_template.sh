#!/usr/bin/env bash

#PBS -l nodes=1:ppn=1
#PBS -l walltime=35:00:00
#PBS -l pmem=4gb
#PBS -M antonin.rovai@erasme.ulb.ac.be
#PBS -m abe

/work/arovai/projects/mri2print/code/freesurfer/reconall/wrapper.sh "SUBJECT_NUMBER_ID"
