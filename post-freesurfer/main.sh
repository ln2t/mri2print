#!/usr/bin/env bash

# This script takes output from the freesurfer reconall jobs and create a (candidate) 3D-printable .stl file
# Adapted from https://riojournal.com/articles.php?id=10398&instance_id=3395669

# Hardcoded stuff

_project="$HOME/projects/3Dprinting/mri2print"
_decimation_target="100000000"
_cortex_filter_script="$_project/code/post-freesurfer/laplacianfilter.new.mlx"
_sub_cortex_filter_script="$_project/code/post-freesurfer/taubin.subcortex.mlx"
# _sub_cortex_filter_script="$_project/code/post-freesurfer/laplacianfilter.new.mlx"

# _singularity_im="$HOME/singularities/freesurfer/fs6.simg"
#
# if [ ! -e "$_singularity_im" ]; then
# 	echo "Error: $_singularity_im not found, abording"
# 	exit 1
# fi

export FREESURFER_HOME="/opt/freesurfer"
source "${FREESURFER_HOME}/SetUpFreeSurfer.sh"

# script

_derivatives="$_project/derivatives"
_subject="sub-$1"

_fs_derivatives="$_derivatives/freesurfer/reconall/${_subject}"

if [ ! -d "$_fs_derivatives" ]; then
	echo "Error: subject Freesurfer derivatives $_fs_derivatives not found, abording"
	exit 1
fi

_aseg="$_fs_derivatives/mri/aseg.mgz"
if [ ! -e "$_aseg" ]; then
	echo "Error: file $_aseg not found, abording"
	exit 1
fi

_meshgeometry="/opt/meshgeometry/meshgeometry_linux"
if [ ! -e "$_meshgeometry" ]; then
	echo "Error: meshgeometry not found at $_meshgeometry, abording"
	exit 1
fi

_tridecimator="/opt/vcglib/apps/tridecimator/tridecimator"
if [ ! -e "$_tridecimator" ]; then
	echo "Error: tridecimator not found at $_tridecimator, abording"
	exit 1
fi

#_meshlabserver="/snap/bin/meshlab.meshlabserver"
_meshlabserver="/usr/bin/meshlabserver"
if [ ! -e "$_meshlabserver" ]; then
	echo "Error: meshlabserver not found at $_meshlabserver, abording"
	exit 1
fi

#_output_dir="$_derivatives/post-freesurfer/${_subject}/dec-${_decimation_target}"
_output_dir="$_derivatives/post-freesurfer/${_subject}"
if [ ! -d "$_output_dir" ]; then
	mkdir -p "$_output_dir"
fi

_work_dir="$_output_dir/work"
if [ -d "$_work_dir" ]; then
	rm -r "$_work_dir"
fi
mkdir -p "$_work_dir"

for _hemi in "rh" "lh"; do
	echo "Doing hemi $_hemi"
	_file="$_fs_derivatives/surf/${_hemi}.pial"

	if [ ! -e "$_file" ]; then
		echo "Error: file $_file not found, abording"
		exit 1
	fi

	_work_prefix="$_work_dir/${_hemi}.pial"
	$_meshgeometry -i "$_file" -o "$_work_prefix.ply"
	$_tridecimator "$_work_prefix.ply" "$_work_prefix.dec.ply" "$_decimation_target"
	$_meshlabserver -i "$_work_prefix.dec.ply" -s "$_cortex_filter_script" -o "$_work_dir/${_hemi}.stl" -m "sa"  # the -m "sa" option is mandatory but very mysterious because absent from help! It allows saving models without binary encoding (I think...); which itself is necessary for some of the manipulations we still have to do...

done

# cp "$_aseg" "$_work_dir"

# singularity "run"  \
# 	-B "$_work_dir:/data" \
# 	-B "$_output_folder:/output" \
# 	"$_singularity_im" \
# 	"mri_convert" "$_aseg" "$_work_dir/subcortical.nii"

mri_convert "$_aseg" "$_work_dir/subcortical.nii"

mri_binarize --i "$_work_dir/subcortical.nii" \
             --match 2 3 24 31 41 42 63 72 77 51 52 13 12 43 50 4 11 26 58 49 10 17 18 53 54 44 5 80 14 15 30 62 \
             --inv \
             --o "$_work_dir/bin.nii"

fslmaths "$_work_dir/subcortical.nii" \
	-mul "$_work_dir/bin.nii" \
	"$_work_dir/subcortical.nii.gz"

cp "$_work_dir/subcortical.nii.gz" "$_work_dir/subcortical_tmp.nii.gz"
gunzip -f "$_work_dir/subcortical_tmp.nii.gz"

for i in 7 8 16 28 46 47 60 251 252 253 254 255
do
    mri_pretess "$_work_dir/subcortical_tmp.nii" \
    $i \
    "$_fs_derivatives/mri/norm.mgz" \
    "$_work_dir/subcortical_tmp.nii"
done

fslmaths "$_work_dir/subcortical_tmp.nii" -bin "$_work_dir/subcortical_bin.nii"

fslmaths "$_work_dir/subcortical_tmp.nii" -roi "126" "-1" "0" "-1" "0" "-1" "0" "-1" -bin "$_work_dir/subcortical_lh_bin.nii" # left
fslmaths "$_work_dir/subcortical_tmp.nii" -roi "0" "126" "0" "-1" "0" "-1" "0" "-1" -bin "$_work_dir/subcortical_rh_bin.nii" # left

mri_tessellate "$_work_dir/subcortical_lh_bin.nii.gz" "1" "$_work_dir/subcortical_lh"
mri_tessellate "$_work_dir/subcortical_rh_bin.nii.gz" "1" "$_work_dir/subcortical_rh"

mris_convert "$_work_dir/subcortical_lh" "$_work_dir/subcortical_tmp_lh.stl"
mris_convert "$_work_dir/subcortical_rh" "$_work_dir/subcortical_tmp_rh.stl"

$_meshlabserver -i "$_work_dir/subcortical_tmp_lh.stl" -s "$_sub_cortex_filter_script" -o "$_work_dir/subcortical_lh.stl" -m "sa"
$_meshlabserver -i "$_work_dir/subcortical_tmp_rh.stl" -s "$_sub_cortex_filter_script" -o "$_work_dir/subcortical_rh.stl" -m "sa"

#exit 0

_full_brain="$_work_dir/full.stl"

echo 'solid '$_full_brain > "$_full_brain"
sed '/solid vcg/d' "$_work_dir/rh.stl" >> "$_full_brain"
sed '/solid vcg/d' "$_work_dir/lh.stl" >> "$_full_brain"
sed '/solid vcg/d' "$_work_dir/subcortical_lh.stl" >> "$_full_brain"
sed '/solid vcg/d' "$_work_dir/subcortical_rh.stl" >> "$_full_brain"
echo 'endsolid '$_full_brain >> "$_full_brain"

_cortex="$_work_dir/cortex.stl"

echo 'solid '$_cortex > "$_cortex"
sed '/solid vcg/d' "$_work_dir/rh.stl" >> "$_cortex"
sed '/solid vcg/d' "$_work_dir/lh.stl" >> "$_cortex"
echo 'endsolid '$_cortex >> "$_cortex"

_subcortex_and_rh="$_work_dir/full_rh.stl"

echo 'solid '$_subcortex_and_rh > "$_subcortex_and_rh"
sed '/solid vcg/d' "$_work_dir/rh.stl" >> "$_subcortex_and_rh"
sed '/solid vcg/d' "$_work_dir/subcortical_rh.stl" >> "$_subcortex_and_rh"
echo 'endsolid '$_subcortex_and_rh >> "$_subcortex_and_rh"

_subcortex_and_lh="$_work_dir/full_lh.stl"

echo 'solid '$_subcortex_and_lh > "$_subcortex_and_lh"
sed '/solid vcg/d' "$_work_dir/lh.stl" >> "$_subcortex_and_lh"
sed '/solid vcg/d' "$_work_dir/subcortical_lh.stl" >> "$_subcortex_and_lh"
echo 'endsolid '$_subcortex_and_lh >> "$_subcortex_and_lh"

_brain_stem_and_cerebellum="$_work_dir/brain_stem_and_cerebellum.stl"

echo 'solid '$_brain_stem_and_cerebellum > "$_brain_stem_and_cerebellum"
sed '/solid vcg/d' "$_work_dir/subcortical_lh.stl" >> "$_brain_stem_and_cerebellum"
sed '/solid vcg/d' "$_work_dir/subcortical_rh.stl" >> "$_brain_stem_and_cerebellum"
echo 'endsolid '$_subcortex_and_lh >> "$_brain_stem_and_cerebellum"

$_meshlabserver -i "$_full_brain" -o "$_output_dir/${_subject}_desc-full.stl"
$_meshlabserver -i "$_cortex" -o "$_output_dir/${_subject}_desc-cortex.stl"
$_meshlabserver -i "$_brain_stem_and_cerebellum" -o "$_output_dir/${_subject}_desc-brain_stem_and_cerebellum.stl"
$_meshlabserver -i "$_work_dir/subcortical_lh.stl" -o "$_output_dir/${_subject}_desc-brain_stem_and_cerebellum_lh.stl"
$_meshlabserver -i "$_work_dir/subcortical_rh.stl" -o "$_output_dir/${_subject}_desc-brain_stem_and_cerebellum_rh.stl"
$_meshlabserver -i "$_subcortex_and_lh" -o "$_output_dir/${_subject}_desc-full_lh.stl"
$_meshlabserver -i "$_subcortex_and_rh" -o "$_output_dir/${_subject}_desc-full_rh.stl"
$_meshlabserver -i "$_work_dir/rh.stl" -o "$_output_dir/${_subject}_desc-cortex_rh.stl"
$_meshlabserver -i "$_work_dir/lh.stl" -o "$_output_dir/${_subject}_desc-cortex_lh.stl"

#rm -r "$_work_dir"

gzip "$_output_dir/"*

exit 0
