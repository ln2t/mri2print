#!/usr/bin/env bash

# This script retrieve the output of some task from hydra to local computer

_source="arovai@hydra.hpc.ulb.be:/work/arovai/projects/mri2print/derivatives/"
_target="/Users/anto/projects/3Dprinting/mri2print/derivatives"

_rsync_options="--itemize-changes --times --recursive"

rsync $_rsync_options "$_source" "$_target"
