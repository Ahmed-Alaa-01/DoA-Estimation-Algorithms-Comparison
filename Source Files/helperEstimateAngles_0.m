function Angles = helperEstimateAngles_0(probVec, angleRes, Nvargs)
% This function is only intended to support this example. It may be changed
% or removed in a future release. 
    arguments
        probVec
        angleRes (:,1) double {mustBeNonempty, mustBeFinite, mustBeVector}
        Nvargs.NumSignalsSource  = []
        Nvargs.Threshold = 0.5
    end

    % Convert dlarray to numeric if needed
    if isa(probVec, "dlarray")
        probVec = extractdata(probVec);
    end
    Angles = cell(size(probVec,2),1);
    for ii = 1:size(probVec,2)
        % Find peaks in the probability vector
        provec = probVec(:,ii);
        % provec = provec./max(provec);
        [peaks, locs] = findpeaks(provec,angleRes);
    
        % Ensure there are enough peaks to extract
        if numel(peaks) < Nvargs.NumSignalsSource
            warning("Number %d: Not enough peaks found in probVec to extract %d peaks.", ...
                ii, Nvargs.NumSignalsSource);
        end
    
        % Get indices of the top peaks
        if isempty(Nvargs.NumSignalsSource)
            idx = find(peaks>Nvargs.Threshold);
        else
            [~, idx] = maxk(peaks, Nvargs.NumSignalsSource);
        end
    
        % Map peak indices to angles
        angles = locs(idx);
        angles = sort(angles);
        angles = angles(:)';
        Angles{ii} = angles;
    end
end