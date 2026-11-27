function [Signals,Scovs, Angles, ula, angleRes] = helperGenerateTrainData_0(Nvargs)
% This function is only intended to support this example. It may be changed
% or removed in a future release. 
arguments
    Nvargs.NoisePower = 1
    Nvargs.ULA = []
    Nvargs.Fc = 300e6
    Nvargs.NAngles = 181
    Nvargs.NSources = [1,2]
    Nvargs.Shuffle logical = true 
    Nvargs.RandomSample = false
    Nvargs.Nsnapshots = 200
    Nvargs.Ndata = 1;
end

Nsnapshots = Nvargs.Nsnapshots; % Number of snapshots
fc = 300e6;
ula = Nvargs.ULA;
Nelements = ula.NumElements;
lambda = physconst("LightSpeed")/fc;
pos = getElementPosition(ula) / lambda; % Element positions in wavelengths

noisePwrs = Nvargs.NoisePower;

% Angle resolution and combinations
nangle = Nvargs.NAngles;
angleRes = linspace(-90, 90, nangle);
angleCombsList = cell(length(Nvargs.NSources));
for ii = 1:length(Nvargs.NSources)
    nsources = Nvargs.NSources(ii);
    angleCombs = nchoosek(angleRes, nsources); % All C(2, 181) combinations
    angleCombsList{ii} = mat2cell(angleCombs,ones(1,length(angleCombs)),nsources);
end
angleCombsAll =  cat(1,angleCombsList{:});

if Nvargs.Shuffle
    angleCombsAll = angleCombsAll(randperm(size(angleCombsAll, 1)), :);
    
end

nsnr = length(noisePwrs);
Signals = zeros(Nsnapshots, Nelements, size(angleCombsAll, 1)*nsnr);
Scovs = zeros(Nelements, Nelements, size(angleCombsAll, 1)*nsnr);
Angles = cell(size(angleCombsAll, 1)*nsnr, 1);

% Generate signals for each angle pair
for ii = 1:size(angleCombsAll, 1)
    az_ang = angleCombsAll{ii, :}; % Select the angle pair
    el_ang = zeros(1, numel(az_ang)); % Elevation is zero
    for jj = 1:nsnr
        noisePwr = noisePwrs(jj);
        % Generate signal using the sensorsig function
        [signal,~,scov] = sensorsig(pos, Nsnapshots, [az_ang; el_ang], noisePwr);
        idx = (ii-1)*nsnr+jj;
        Signals(:, :, idx) = signal;
        Scovs(:, :, idx) = scov;
        Angles{idx} = az_ang;
    end
end
end