function segment(root, subject)

t1w = [root filesep 'rawdata' filesep 'sub-' subject filesep 'sub-' subject '_desc-t1w.nii'];
output_dir = [root filesep 'derivatives' filesep 'matlab' filesep 'sub-' subject];

if which('spm')
    [spm_dir, ~, ~] = fileparts(which('spm'));
else
    custom_disp('Error: spm not found!')
    return;
end

[t1w_dir, t1w_name, t1w_ext] = fileparts(t1w);

clear matlabbatch

tpm_dir = [spm_dir filesep 'tpm' filesep];

matlabbatch{1}.spm.spatial.preproc.channel.vols = {[t1w ',1']};
matlabbatch{1}.spm.spatial.preproc.channel.biasreg = 0.001;
matlabbatch{1}.spm.spatial.preproc.channel.biasfwhm = 60;
matlabbatch{1}.spm.spatial.preproc.channel.write = [0 0];
matlabbatch{1}.spm.spatial.preproc.tissue(1).tpm = {[tpm_dir 'TPM.nii,1']};
matlabbatch{1}.spm.spatial.preproc.tissue(1).ngaus = 1;
matlabbatch{1}.spm.spatial.preproc.tissue(1).native = [1 0];
matlabbatch{1}.spm.spatial.preproc.tissue(1).warped = [0 0];
matlabbatch{1}.spm.spatial.preproc.tissue(2).tpm = {[tpm_dir 'TPM.nii,2']};
matlabbatch{1}.spm.spatial.preproc.tissue(2).ngaus = 1;
matlabbatch{1}.spm.spatial.preproc.tissue(2).native = [1 0];
matlabbatch{1}.spm.spatial.preproc.tissue(2).warped = [0 0];
matlabbatch{1}.spm.spatial.preproc.tissue(3).tpm = {[tpm_dir 'TPM.nii,3']};
matlabbatch{1}.spm.spatial.preproc.tissue(3).ngaus = 2;
matlabbatch{1}.spm.spatial.preproc.tissue(3).native = [1 0];
matlabbatch{1}.spm.spatial.preproc.tissue(3).warped = [0 0];
matlabbatch{1}.spm.spatial.preproc.tissue(4).tpm = {[tpm_dir 'TPM.nii,4']};
matlabbatch{1}.spm.spatial.preproc.tissue(4).ngaus = 3;
matlabbatch{1}.spm.spatial.preproc.tissue(4).native = [1 0];
matlabbatch{1}.spm.spatial.preproc.tissue(4).warped = [0 0];
matlabbatch{1}.spm.spatial.preproc.tissue(5).tpm = {[tpm_dir 'TPM.nii,5']};
matlabbatch{1}.spm.spatial.preproc.tissue(5).ngaus = 4;
matlabbatch{1}.spm.spatial.preproc.tissue(5).native = [1 0];
matlabbatch{1}.spm.spatial.preproc.tissue(5).warped = [0 0];
matlabbatch{1}.spm.spatial.preproc.tissue(6).tpm = {[tpm_dir 'TPM.nii,6']};
matlabbatch{1}.spm.spatial.preproc.tissue(6).ngaus = 2;
matlabbatch{1}.spm.spatial.preproc.tissue(6).native = [0 0];
matlabbatch{1}.spm.spatial.preproc.tissue(6).warped = [0 0];
matlabbatch{1}.spm.spatial.preproc.warp.mrf = 1;
matlabbatch{1}.spm.spatial.preproc.warp.cleanup = 1;
matlabbatch{1}.spm.spatial.preproc.warp.reg = [0 0.001 0.5 0.05 0.2];
matlabbatch{1}.spm.spatial.preproc.warp.affreg = 'mni';
matlabbatch{1}.spm.spatial.preproc.warp.fwhm = 0;
matlabbatch{1}.spm.spatial.preproc.warp.samp = 3;
matlabbatch{1}.spm.spatial.preproc.warp.write = [0 0];

spm('defaults', 'FMRI');
spm_jobman('run', matlabbatch);

% movefile output_dir to appropriate location, rename and cleaning

c1 = [t1w_dir filesep 'c1' t1w_name t1w_ext];
c2 = [t1w_dir filesep 'c2' t1w_name t1w_ext];
c3 = [t1w_dir filesep 'c3' t1w_name t1w_ext];
c4 = [t1w_dir filesep 'c4' t1w_name t1w_ext];
c5 = [t1w_dir filesep 'c5' t1w_name t1w_ext];
seg8 = [t1w_dir filesep t1w_name '_seg8.mat'];

gm = [output_dir filesep 'sub-' subject '_desc-mask_label-gm' t1w_ext];
wm = [output_dir filesep 'sub-' subject '_desc-mask_label-wm' t1w_ext];
csf = [output_dir filesep 'sub-' subject '_desc-mask_label-csf' t1w_ext];
skull = [output_dir filesep 'sub-' subject '_desc-mask_label-skull' t1w_ext];
skin = [output_dir filesep 'sub-' subject '_desc-mask_label-skin' t1w_ext];

movefile(c1, gm);
movefile(c2, wm);
movefile(c3, csf);
movefile(c4, skull);
movefile(c5, skin);
delete(seg8)

end