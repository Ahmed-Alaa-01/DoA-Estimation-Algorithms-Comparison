function [Signals, Scovs, Angles] = helperGenerateTestData_0(Nvargs)
% This function is only intended to support this example. It may be changed
% or removed in a future release. 
arguments
    Nvargs.NumElements = 8;
    Nvargs.NumSnapshots = 100;
    Nvargs.NoisePower = 1;
    Nvargs.ULA = [];
    Nvargs.Fc = 300e6;  
    Nvargs.SourceAngles = [];
    Nvargs.AngleStepSize = 1;
    Nvargs.SourceAngleDiff = []; % Difference between the two angles
end

% Constants and Parameters
fc = Nvargs.Fc;
lambda = physconst("LightSpeed")/fc; % Wavelength

% Create ULA if not provided
if isempty(Nvargs.ULA)
    ula = phased.ULA(NumElements=Nvargs.NumElements, ...
        ElementSpacing=lambda/2);
else
    ula = Nvargs.ULA;
end
Nelements = ula.NumElements;
pos = getElementPosition(ula) / lambda; % Element position in wavelengths
noisePwr = Nvargs.NoisePower; % Noise power

if ~isempty(Nvargs.SourceAngleDiff)
    angleDiff = Nvargs.SourceAngleDiff;

    %Generate linearly spaced azimuth angle for the first angle
    angle1 = -90:Nvargs.AngleStepSize:90 - angleDiff;
    Nsignals = length(angle1);

    % Initialize Outputs
    Signals = zeros(Nvargs.NumSnapshots, Nelements, Nsignals);
    Scovs = zeros(Nelements, Nelements, Nsignals);
    Angles = cell(Nsignals, 1);

    % Generate Signals
    el_ang = zeros(1, 2); % Elevation angles are zero

    for ii = 1:Nsignals
        % Calculate angle2 based on angle1 and angleDiff
        angle2 = angle1(ii) + angleDiff;  
        az_ang = [angle1(ii), angle2];
        % Generate Signal
        [signal,~,scov] = sensorsig(pos, ...
            Nvargs.NumSnapshots, ...
            [az_ang; el_ang], ...
            noisePwr);
        Signals(:, :, ii) = signal;
        Scovs(:, :, ii) = scov;
        Angles{ii} = az_ang;
    end
else
    % Generate Signals
    az_ang = Nvargs.SourceAngles;
    el_ang = zeros(1, length(az_ang)); % Elevation angles are zero
    [signal,~,scov] = sensorsig(pos, ...
        Nvargs.NumSnapshots, ...
        [az_ang; el_ang], ...
        noisePwr);
    Signals(:, :, 1) = signal;
    Scovs(:, :, 1) = scov;
    Angles{1} = az_ang;
end
end