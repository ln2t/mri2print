#!/usr/bin/env bash

# This is a wrapper for the reconall program from the FreeSurfer suite

_project="/Users/anto/projects/3Dprinting/mri2print" # root directory of this project

_rawdata="$_project/rawdata"
_subject="$1"

if [ -z "$_subject" ]; then
	echo "Error: must give a subject name as input"
	exit 1
fi

_subject_rawdata="$_rawdata/sub-${_subject}"
_t1w_gz="$_subject_rawdata/sub-${_subject}_desc-t1w.nii.gz"

if [ ! -e "$_t1w_gz" ]; then
	echo "Error: $_t1w_gz not found"
	exit 1
fi

_derivatives="$_project/derivatives"
_fs_derivatives="$_derivatives/freesurfer"
_subject_derivatives="$_fs_derivatives/sub-${_subject}"
_logfile="$_fs_derivatives/sub-${_subject}-logfile.txt"

#if [ ! -d "$_subject_derivatives" ]; then
#	mkdir -p "$_subject_derivatives"
#fi

touch "$_logfile"
echo "========================================" | tee -a "$_logfile"
echo "Starting FreeSurfer recon-all on $(date)" | tee -a "$_logfile"
echo "========================================" | tee -a "$_logfile"

# FreeSurfer init

export FREESURFER_HOME="/Applications/freesurfer"
source "${FREESURFER_HOME}/SetUpFreeSurfer.sh"

# Script

if [ -z $(which "mri_convert") ]; then
	echo "Error: no mri_convert command found"
	exit 1
fi

#if [ ! -d "$_subject_derivatives/mri/orig" ]; then
#	mkdir -p "$_subject_derivatives/mri/orig"
#fi

#if [ ! -e "$_subject_derivatives/mri/orig/001.mgz" ]; then
	# mri_convert "$_t1w_gz" "$_subject_derivatives/mri/orig/001.mgz"
#fi

if [ -z $(which "recon-all") ]; then
	echo "Error: no recon-all command found"
	exit 1
fi

_fs_logfile="fs_logfile.txt"

#recon-all -subjid "sub-${_subject}" -all -time -log "$_fs_logfile" -nuintensitycor-3T -sd "$_fs_derivatives" -parallel  | tee -a "$_logfile"
echo | tee -a "$_logfile"
echo "Task with autorecon2 started on $(date)" | tee -a "$_logfile"
echo "========================================" | tee -a "$_logfile"
echo | tee -a "$_logfile"

#recon-all -subjid "sub-${_subject}" -autorecon1 -cw256 -time -log "$_fs_logfile" -i "$_t1w_gz" -3T -sd "$_fs_derivatives" -parallel  | tee -a "$_logfile"
recon-all -subjid "sub-${_subject}" -autorecon2 -cw256 -time -log "$_fs_logfile" -sd "$_fs_derivatives" -parallel  | tee -a "$_logfile"

echo | tee -a "$_logfile"
echo "Task with autorecon2 finished on $(date)" | tee -a "$_logfile"
echo "========================================" | tee -a "$_logfile"
echo | tee -a "$_logfile"

# echo | tee -a "$_logfile"
# echo "Task with autorecon2 started on $(date)" | tee -a "$_logfile"
# echo "========================================" | tee -a "$_logfile"
# echo | tee -a "$_logfile"
#
# recon-all -subjid "sub-${_subject}" -autorecon2 -time -log "$_fs_logfile" -nuintensitycor-3T -sd "$_fs_derivatives" -parallel  | tee -a "$_logfile"
#
# echo | tee -a "$_logfile"
# echo "Task with autorecon2 finished on $(date)" | tee -a "$_logfile"
# echo "========================================" | tee -a "$_logfile"
# echo | tee -a "$_logfile"
#
# echo | tee -a "$_logfile"
# echo "Task with autorecon3 started on $(date)" | tee -a "$_logfile"
# echo "========================================" | tee -a "$_logfile"
# echo | tee -a "$_logfile"
#
# recon-all -subjid "sub-${_subject}" -autorecon3 -time -log "$_fs_logfile" -nuintensitycor-3T -sd "$_fs_derivatives" -parallel  | tee -a "$_logfile"
#
# echo | tee -a "$_logfile"
# echo "Task with autorecon3 finished on $(date)" | tee -a "$_logfile"
# echo "========================================" | tee -a "$_logfile"
# echo | tee -a "$_logfile"

exit 0

# Create 3D Model of Cortical Areas

mris_convert --combinesurfs $SUBJECTS_DIR/${subject}/surf/lh.pial $SUBJECTS_DIR/${subject}/surf/rh.pial \
             $SUBJECTS_DIR/cortical.stl

# Extract the Subcortial Areas of Interest

# First, convert aseg.mgz into NIfTI format
mri_convert $SUBJECTS_DIR/${subject}/mri/aseg.mgz $SUBJECTS_DIR/subcortical.nii

# Second, binarize all Areas that you're not interested and inverse the binarization
mri_binarize --i $SUBJECTS_DIR/subcortical.nii \
             --match 2 3 24 31 41 42 63 72 77 51 52 13 12 43 50 4 11 26 58 49 10 17 18 53 54 44 5 80 14 15 30 62 \
             --inv \
             --o $SUBJECTS_DIR/bin.nii

# Third, multiply the original aseg.mgz file with the binarized files
fslmaths $SUBJECTS_DIR/subcortical.nii \
         -mul $SUBJECTS_DIR/bin.nii \
         $SUBJECTS_DIR/subcortical.nii.gz

# Create 3D Model of Subcortical Areas

# Copy original file to create a temporary file
cp $SUBJECTS_DIR/subcortical.nii.gz $SUBJECTS_DIR/subcortical_tmp.nii.gz

# Unzip this file
gunzip -f $SUBJECTS_DIR/subcortical_tmp.nii.gz

# Check all areas of interest for wholes and fill them out if necessary
for i in 7 8 16 28 46 47 60 251 252 253 254 255
do
    mri_pretess $SUBJECTS_DIR/subcortical_tmp.nii \
    $i \
    $SUBJECTS_DIR/${subject}/mri/norm.mgz \
    $SUBJECTS_DIR/subcortical_tmp.nii
done

# Binarize the whole volume
fslmaths $SUBJECTS_DIR/subcortical_tmp.nii -bin $SUBJECTS_DIR/subcortical_bin.nii

# Create a surface model of the binarized volume with mri_tessellate
mri_tessellate $SUBJECTS_DIR/subcortical_bin.nii.gz 1 $SUBJECTS_DIR/subcortical

# Convert binary surface output into stl format
mris_convert $SUBJECTS_DIR/subcortical $SUBJECTS_DIR/subcortical.stl

# Combine Cortical and Subcortial 3D Models

echo 'solid '$SUBJECTS_DIR'/final.stl' > $SUBJECTS_DIR/final.stl
sed '/solid vcg/d' $SUBJECTS_DIR/cortical.stl >> $SUBJECTS_DIR/final.stl
sed '/solid vcg/d' $SUBJECTS_DIR/subcortical.stl >> $SUBJECTS_DIR/final.stl
echo 'endsolid '$SUBJECTS_DIR'/final.stl' >> $SUBJECTS_DIR/final.stl

# Clean-up Temporary Output

rm $SUBJECTS_DIR/bin.nii \
   $SUBJECTS_DIR/subcortical_bin.nii.gz \
   $SUBJECTS_DIR/subcortical_tmp.nii \
   $SUBJECTS_DIR/subcortical.nii \
   $SUBJECTS_DIR/subcortical.nii.gz \
   $SUBJECTS_DIR/subcortical
