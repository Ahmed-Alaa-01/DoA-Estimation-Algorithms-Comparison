%% Data set Preparation
fc = 300e6;
lambda = physconst("LightSpeed")/fc;
ula = phased.ULA(NumElements=8,ElementSpacing=lambda/2);
nsanpshots = 200;
angleGrid = -90:1:90;
rng("default")
[signalsTrain,scovsTrain,anglesTrain] = helperGenerateTrainData_0(NoisePower=[0,1,2,5], ...
    Shuffle=true, ...
    ULA=ula, ...
    Nsnapshots=nsanpshots);
ndata = length(anglesTrain);
sigCov = zeros([size(signalsTrain,2) size(signalsTrain,2) 1 size(signalsTrain,3)]);
sigCov(:,:,1,:) = real(scovsTrain);
sigCov(:,:,2,:) = imag(scovsTrain);
whos sigCov
anglesBinaryVec = zeros([length(angleGrid) size(signalsTrain,3) ]);
for ii = 1:ndata
    angleSet = anglesTrain{ii};
    anglesBinaryVec(:,ii) = ismember(angleGrid,angleSet);
end
ii = randi(ndata);
signal = signalsTrain(:,:,ii);
scanAngles = linspace(-90,90,181);
musicEstimator = phased.MUSICEstimator(SensorArray=ula, ...
    OperatingFrequency=fc, ...
    ScanAngles=scanAngles, ...
    DOAOutputPort=true, ...
    NumSignalsSource="Auto");
ymusic = musicEstimator(signal);
plot(scanAngles,ymusic./max(ymusic))
hold on
stem(scanAngles,anglesBinaryVec(:,ii))
hold off
title("MUSIC Pseudospectrum")
grid on
box on

%% DOA Estimation Using Deep Learning
% Define CNN Architecture
kern_size1 = 3;
kern_size2 = 2;
m = size(scovsTrain,1);
r = length(angleGrid);
layers = [
    imageInputLayer([m m 2],Normalization="none")
    convolution2dLayer(kern_size1, 256, Padding="same")
    batchNormalizationLayer()
    reluLayer()
    convolution2dLayer(kern_size2, 256, Padding="same")
    batchNormalizationLayer()
    reluLayer()
    convolution2dLayer(kern_size2, 256, Padding="same")
    batchNormalizationLayer()
    reluLayer()
    convolution2dLayer(kern_size2, 256, Padding="same")
    batchNormalizationLayer()
    reluLayer()
    fullyConnectedLayer(4096)
    reluLayer()
    dropoutLayer(0.3)
    fullyConnectedLayer(2048)
    reluLayer()
    dropoutLayer(0.3)
    fullyConnectedLayer(1024)
    reluLayer()
    dropoutLayer(0.3)
    fullyConnectedLayer(r,WeightsInitializer="glorot")
    sigmoidLayer()
    ];
% Split the data set into training and validation sets
N = ndata;
trainIdx = 1:floor(0.8*N);
validIdx = floor(0.9*N)+1:N;
trainData = dlarray(sigCov(:,:,:,trainIdx),"SSCB");
trainLabels = dlarray(anglesBinaryVec(:,trainIdx),"CB");
validData = dlarray(sigCov(:,:,:,validIdx),"SSCB");
validLabels = dlarray(anglesBinaryVec(:,validIdx),"CB");
% Train The Network
function loss = customLoss(y,t) %#ok<DEFNU>
    loss = crossentropy(y,t,t*10+1,ClassificationMode="multilabel");
end
metric = accuracyMetric(ClassificationMode="multilabel");
options = trainingOptions("adam", ...
    InitialLearnRate=1e-4, ...
    MaxEpochs=2000, ...
    MiniBatchSize=5000, ...
    Shuffle="every-epoch", ...
    Verbose=true, ...
    Plots="training-progress", ...
    ExecutionEnvironment="auto", ...
    Metrics=metric, ...
    OutputNetwork="last-iteration");
% Train the model using the customized cross-entropy loss function.
trainNow = false;
if trainNow
    deepDOAEstimator = trainnet(trainData,trainLabels,layers,@(y,t)customLoss(y,t),options); %#ok<UNRCH>
else
    datasetZipFile = matlab.internal.examples.downloadSupportFile('SPT','data/deepDOACNNModel.zip');
    datasetFolder = fullfile(fileparts(datasetZipFile),'deepDOACNNModel');
if ~exist(datasetFolder,'dir')
        unzip(datasetZipFile,datasetFolder);
end
    file = load(fullfile(datasetFolder,"deepDOACNNModel.mat"));
    deepDOAEstimator = file.deepDOAEstimator;
end

% === ESPRIT Estimator Definition (Added) ===
espritEstimator = phased.ESPRITEstimator(SensorArray=ula, ...
    OperatingFrequency=fc, ...
    NumSignalsSource="Property", ...
    NumSignals=2);

% === Root-MUSIC Estimator Definition (Added) ===
rootMusicEstimator = phased.RootMUSICEstimator( ...
    SensorArray=ula, ...
    OperatingFrequency=fc, ...
    NumSignalsSource="Property", ...
    NumSignals=2);

rootMusicEstimatorAuto = phased.RootMUSICEstimator( ...
    SensorArray=ula, ...
    OperatingFrequency=fc, ...
    NumSignalsSource="Auto");

% Compare the MUSIC estimator's pseudospectrum with the deep DOA estimator + ESPRIT
rng("default")
idxList = randi(length(validIdx),[1,4]);
figure(Position=[0 0 3000 600])           % ← height increased to fit 4 rows
tiledlayout(4,4)                          % ← changed from 3×4 to 4×4 to accommodate Root-MUSIC
colors = lines(2);

% Define ESPRIT estimator once (auto source number, just like MUSIC)
espritEstimatorPlot = phased.ESPRITEstimator(SensorArray=ula, ...
    OperatingFrequency=fc, ...
    NumSignalsSource="Auto", ...
    NumSignalsMethod="MDL");

for ii = 1:length(idxList)
    idx = validIdx(idxList(ii));
    signal = signalsTrain(:,:,idx);
    
    % MUSIC
    [ymusic, angsM] = musicEstimator(signal);
    
    % Deep DOA
    scov = sigCov(:,:,:,idx);
    probVec = minibatchpredict(deepDOAEstimator, dlarray(scov,"SSCB"));
    
    % ESPRIT
    [angsE] = espritEstimatorPlot(signal);   % ← only added line
    
    % Root-MUSIC (fixed 2 sources)
    angsR = rootMusicEstimator(signal);
    
    % Row 1: MUSIC Pseudospectrum
    nexttile(ii)
    plot(scanAngles, ymusic./max(ymusic))
    title("MUSIC Pseudospectrum")
    xline(anglesTrain{idx}, "--", Color=colors(2,:))
    grid on
    box on
    
    % Row 2: Deep DOA Probability Vector
    nexttile(ii+4)
    plot(angleGrid, probVec)
    xline(anglesTrain{idx}, "--", Color=colors(2,:))
    title("Deep DOA Estimator Probability Vector")
    xlabel("Angle")
    ylabel("Probability")
    box on
    grid on
    
    % Row 3: ESPRIT Estimated Angles (stem plot for clarity)
    nexttile(ii+8)
    stem(angsE, ones(size(angsE)), 'filled', 'MarkerSize', 8, 'LineWidth', 1.5)
    hold on
    xline(anglesTrain{idx}, "--", Color=colors(2,:))
    hold off
    title("ESPRIT Estimated Angles")
    xlabel("Angle")
    ylabel("Detected")
    xlim([-90 90])
    ylim([0 1.5])
    grid on
    box on
    
    % Row 4: Root-MUSIC Estimated Angles
    nexttile(ii+12)
    stem(angsR, ones(size(angsR)), 'filled', 'MarkerSize', 8, 'LineWidth', 1.5, 'Color', [0.8500 0.3250 0.0980])
    hold on
    xline(anglesTrain{idx}, "--", Color=colors(2,:))
    hold off
    title("Root-MUSIC Estimated Angles")
    xlabel("Angle")
    ylabel("Detected")
    xlim([-90 90])
    ylim([0 1.5])
    grid on
    box on
end

% Determine Optimal Threshold for Unknown Number of Sources
validProbVec = minibatchpredict(deepDOAEstimator,dlarray(sigCov(:,:,:,validIdx),"SSCB"));
thresholds = linspace(0,1,200);
accuracies = zeros(size(thresholds));
nsourcesAct = cellfun(@(x)numel(x),anglesTrain(validIdx),UniformOutput=true);
validProbVecNorm = extractdata(validProbVec);
peaksArray = cell(1,size(validProbVec,2));
for col = 1:size(validProbVec,2)
    peaksArray{col} = findpeaks(validProbVecNorm(:,col),MinPeakHeight=0.05);
end
for i = 1:length(thresholds)
    threshold = thresholds(i);
    nsourcesEst = cellfun(@(peaks)numel(peaks(peaks>threshold)),peaksArray)';
    accuracies(i) = sum(nsourcesAct==nsourcesEst)/numel(nsourcesAct);
end
[maxAccuracy, bestIdx] = max(accuracies);
bestThreshold = thresholds(bestIdx);
figure
plot(thresholds,accuracies,LineWidth=2)
xline(bestThreshold,"--",LineWidth=2,Color=colors(2,:))
xlabel("Threshold")
ylabel("Accuracy")
title(["Threshold vs. Accuracy" ...
"Max Accuracy = "+maxAccuracy ...
"Optimal Threshold = "+bestThreshold])
ylim([0 1])
grid on
box on

%% Performance Evaluation with Known Number of Sources Scenario
musicEstimator2Sources = phased.MUSICEstimator(SensorArray=ula, ...
    OperatingFrequency=fc, ...
    ScanAngles=scanAngles, ...
    DOAOutputPort=true, NumSignalsSource="Property", NumSignals=2);

% Performance Comparison of Two DOA Estimators for Off-Grid Sources with 10 degrees Angular Separation at 0 dB SNR and 500 Snapshots
angleDiff = 10;
angleSweepStepSize = 0.73;
angleList = -90:angleSweepStepSize:90 - angleDiff;
nAnglePairs = length(angleList);
nsamples = 1;
signalTest = cell(nAnglePairs*nsamples,1);
scovTest = cell(nAnglePairs*nsamples,1);
AnglesTest = cell(nAnglePairs*nsamples,1);
n = 0;
for ii = 1:nAnglePairs
    anglePair = [angleList(ii) angleList(ii)+angleDiff];
    n = n+1;
    [signal,scov,angle] = helperGenerateTestData_0( ...
        SourceAngles=anglePair, ...
        NoisePower=1, ...
        NumSnapshots=500,ULA=ula);
    signalTest{n} = signal;
    scovTest{n} = cat(3,real(scov),imag(scov));
    AnglesTest{n} = anglePair;
end

% Estimate DOA using the deep DOA estimator
scovTestMat = cat(4,scovTest{:});
probVec = minibatchpredict(deepDOAEstimator,dlarray(scovTestMat,"SSCB"));
detectedAnglesNet = helperEstimateAngles_0(probVec,angleGrid,NumSignalsSource=2);

% Estimate DOA using the MUSIC DOA estimator
detectedAnglesMUSIC = cell(length(signalTest),1);
for ii = 1:length(signalTest)
    covmat = scovTest{ii};
    covmat = covmat(:,:,1)+1j*covmat(:,:,2);
    doas = musicdoa(covmat,2,ScanAngles=angleGrid);
    detectedAnglesMUSIC{ii} = sort(doas);
end

% Estimate DOA using ESPRIT (Added Block)
detectedAnglesESPRIT = cell(length(signalTest),1);
for ii = 1:length(signalTest)
    signal = signalTest{ii};
    eng = espritEstimator(signal);
    detectedAnglesESPRIT{ii} = sort(eng);
end

% Estimate DOA using Root-MUSIC (Added Block)
detectedAnglesRootMUSIC = cell(length(signalTest),1);
for ii = 1:length(signalTest)
    signal = signalTest{ii};
    eng = rootMusicEstimator(signal);
    detectedAnglesRootMUSIC{ii} = sort(eng);
end

% Plot and compare the angles estimated by the four estimators
helperPlotAngleSweepTest_1(AnglesTest, detectedAnglesMUSIC, detectedAnglesNet, detectedAnglesESPRIT, detectedAnglesRootMUSIC)

%% Performance Comparison of the Two DOA Estimators Across Low-SNR Regimes
SNRList = -15:2:1;
noisePowerList = db2pow(-SNRList);
nsamples = 500;
nSettings = length(noisePowerList);
signalTest = cell(nSettings*nsamples,1);
scovTest = cell(nSettings*nsamples,1);
AnglesTest = cell(nSettings*nsamples,1);
n = 0;
for ii = 1:nSettings
    noisePower = noisePowerList(ii);
for jj = 1:nsamples
        n = n+1;
        [signal,scov,angles] = helperGenerateTestData_0( ...
            SourceAngles=[10,15], ...
            NoisePower=noisePower, ...
            NumSnapshots=500,ULA=ula);
        signalTest{n} = signal;
        scovTest{n} = cat(3,real(scov),imag(scov));
        AnglesTest{n} = angles{:};
end
end

% Estimate DOA using the deep MUSIC estimator.
detectedAnglesMUSIC = cell(length(AnglesTest),1);
for ii = 1:length(signalTest)
    signal = signalTest{ii};
    [~,ang] = musicEstimator2Sources(signal);
    detectedAnglesMUSIC{ii} = sort(ang);
end

% Estimate DOA using the deep DOA estimator.
scovTestSNRTensor = dlarray(cat(4,scovTest{:}),"SSCB");
probVec = minibatchpredict(deepDOAEstimator,scovTestSNRTensor);
detectedAnglesDeep = helperEstimateAngles_0(probVec,angleGrid,NumSignalsSource=2);

% Estimate DOA using ESPRIT 
detectedAnglesESPRIT = cell(length(AnglesTest),1);
for ii = 1:length(signalTest)
    signal = signalTest{ii};
    eng = espritEstimator(signal);
    detectedAnglesESPRIT{ii} = sort(eng);
end

% Estimate DOA using RootMUSIC
detectedAnglesRootMUSIC = cell(length(AnglesTest),1);
for ii = 1:length(signalTest)
    signal = signalTest{ii};
    eng = rootMusicEstimator(signal);
    detectedAnglesRootMUSIC{ii} = sort(eng);
end

% Calculate the average angular estimation error for all four methods.
errorDeep = cellfun(@(x,y)sum(abs(x-y)),detectedAnglesDeep,AnglesTest);
errorDeep = reshape(errorDeep,nsamples,[]);
errorDeep = mean(errorDeep,1);
errorMUSIC = cellfun(@(x,y)sum(abs(x-y)),detectedAnglesMUSIC,AnglesTest);
errorMUSIC = reshape(errorMUSIC,nsamples,[]);
errorMUSIC = mean(errorMUSIC,1);
errorESPRIT = cellfun(@(x,y)sum(abs(x-y)),detectedAnglesESPRIT,AnglesTest);
errorESPRIT = reshape(errorESPRIT,nsamples,[]);
errorESPRIT = mean(errorESPRIT,1);
errorRootMUSIC = cellfun(@(x,y)sum(abs(x-y)),detectedAnglesRootMUSIC,AnglesTest);
errorRootMUSIC = reshape(errorRootMUSIC,nsamples,[]);
errorRootMUSIC = mean(errorRootMUSIC,1);

% Plot Results
figure
plot(SNRList,errorMUSIC)
hold on
plot(SNRList,errorDeep)
plot(SNRList,errorESPRIT)
plot(SNRList,errorRootMUSIC,'--','LineWidth',1.5)
hold off
grid on
box on
ylabel("Error (degrees)")
xlabel("SNR (dB)")
title("Estimation Error Across SNR Levels")
legend(["MUSIC" "Deep DOA Estimator" "ESPRIT" "Root-MUSIC"],Location="best")
xlim([-15 1])

%% Performance Comparison Across Snapshots
numSnapshotsList = 500:-50:50;
nsamples = 500;
nSettings = length(numSnapshotsList);
signalTest = cell(nSettings*nsamples,1);
scovTest = cell(nSettings*nsamples,1);
AnglesTest = cell(nSettings*nsamples,1);
n=0;
for ii = 1:nSettings
    numSnapshots = numSnapshotsList(ii);
for jj = 1:nsamples
        n = n+1;
        [signal,scov,angles] = helperGenerateTestData_0(SourceAngles=[10,15], ...
            NoisePower=1, ...
            NumSnapshots=numSnapshots, ...
            ULA=ula);
        signalTest{n} = signal;
        scovTest{n} = cat(3,real(scov),imag(scov));
        AnglesTest{n} = angles{:};
end
end

% Estimate DOA using the deep MUSIC estimator
detectedAnglesMUSIC = cell(length(signalTest),1);
for ii = 1:length(signalTest)
    signal = signalTest{ii};
    [~,ang] = musicEstimator2Sources(signal);
    detectedAnglesMUSIC{ii} = sort(ang);
end

% Estimate DOA using the deep DOA estimator
scovTestSNRTensor = dlarray(cat(4,scovTest{:}),"SSCB");
probVec = minibatchpredict(deepDOAEstimator,scovTestSNRTensor);
detectedAnglesDeep = helperEstimateAngles_0(probVec,angleGrid,NumSignalsSource=2);

% Estimate DOA using ESPRIT (Added Block)
detectedAnglesESPRIT = cell(length(signalTest),1);
for ii = 1:length(signalTest)
    signal = signalTest{ii};
    eng = espritEstimator(signal);
    detectedAnglesESPRIT{ii} = sort(eng);
end

% Estimate DOA using Root-MUSIC
detectedAnglesRootMUSIC = cell(length(signalTest),1);
for ii = 1:length(signalTest)
    signal = signalTest{ii};
    eng = rootMusicEstimator(signal);
    detectedAnglesRootMUSIC{ii} = sort(eng);
end

% Calculate the average angular estimation error for all four methods
errorDeep = cellfun(@(x,y)sum(abs(x-y)),detectedAnglesDeep,AnglesTest);
errorDeep = reshape(errorDeep,nsamples,[]);
errorDeep = mean(errorDeep,1);
errorMUSIC = cellfun(@(x,y)sum(abs(x-y)),detectedAnglesMUSIC,AnglesTest);
errorMUSIC = reshape(errorMUSIC,nsamples,[]);
errorMUSIC = mean(errorMUSIC,1);
errorESPRIT = cellfun(@(x,y)sum(abs(x-y)),detectedAnglesESPRIT,AnglesTest);
errorESPRIT = reshape(errorESPRIT,nsamples,[]);
errorESPRIT = mean(errorESPRIT,1);
errorRootMUSIC = cellfun(@(x,y)sum(abs(x-y)),detectedAnglesRootMUSIC,AnglesTest);
errorRootMUSIC = reshape(errorRootMUSIC,nsamples,[]);
errorRootMUSIC = mean(errorRootMUSIC,1);

% Plot Results
figure
plot(numSnapshotsList,errorMUSIC)
hold on
plot(numSnapshotsList,errorDeep)
plot(numSnapshotsList,errorESPRIT)
plot(numSnapshotsList,errorRootMUSIC,'--','LineWidth',1.5)
hold off
grid on
box on
ylabel("Error (degrees)")
xlabel("Snapshots")
title("Estimation Error Across Snapshots")
legend(["MUSIC","Deep DOA Estimator","ESPRIT","Root-MUSIC"],Location="best")

%% Performance Evaluation with Unknown Number of Sources
randomPairs = randi([-90,90],500,2);
randomSingles = randi([-90,90],500,1);
angleList = [mat2cell(randomPairs,ones(500,1),2);num2cell(randomSingles)];
n=0;
nSettings = length(angleList);
nsamples = 1;
signalTest = cell(nSettings*nsamples,1);
scovTest = cell(nSettings*nsamples,1);
AnglesTest = cell(nSettings*nsamples,1);
for ii = 1:nSettings
    angles = angleList{ii};
for jj = 1:nsamples
        n = n+1;
        [signal,scov,angle] = helperGenerateTestData_0(SourceAngles=angles,NoisePower=2,NumSnapshots=500);
        signalTest{n} = signal;
        scovTest{n} = cat(3,real(scov),imag(scov));
        AnglesTest{n} = angle{:};
end
end

% Estimate DOA using the deep DOA estimator
scovTestSNRTensor = cat(4,scovTest{:});
probVec = minibatchpredict(deepDOAEstimator,dlarray(scovTestSNRTensor,"SSCB"));
detectedAnglesNet = helperEstimateAngles_0(probVec,angleGrid,Threshold=bestThreshold);

% For Automatic Number Of Sources
musicEstimatorAutoSources = phased.MUSICEstimator(SensorArray=ula, ...
    OperatingFrequency=fc, ...
    ScanAngles=scanAngles, ...
    DOAOutputPort=true, ...
    NumSignalsSource="Auto");

% Estimate DOA using the MUSIC estimator
detectedAnglesMUSIC = cell(length(signalTest),1);
for ii = 1:length(signalTest)
    signal = signalTest{ii};
    [~, ang] = musicEstimatorAutoSources(signal);
    detectedAnglesMUSIC{ii} = sort(ang);
end

% For Automatic Number Of Sources  

espritEstimatorAutoSources = phased.ESPRITEstimator(SensorArray=ula, ...
    OperatingFrequency=fc, ...
    NumSignalsSource="Auto");

% Estimate DOA using the ESPRIT estimator
detectedAnglesESPRIT = cell(length(signalTest),1);
for ii = 1:length(signalTest)
    signal = signalTest{ii};
    [eng] = espritEstimatorAutoSources(signal);
    detectedAnglesESPRIT{ii} = sort(eng);
end

% Estimate DOA using Root-MUSIC with automatic source number
detectedAnglesRootMUSIC = cell(length(signalTest),1);
for ii = 1:length(signalTest)
    signal = signalTest{ii};
    eng = rootMusicEstimatorAuto(signal);
    detectedAnglesRootMUSIC{ii} = sort(eng);
end

% Compare the accuracy of source number estimation between the four methods
helperPlotConfusionChart_1(detectedAnglesMUSIC, detectedAnglesNet, AnglesTest, detectedAnglesESPRIT, detectedAnglesRootMUSIC)

% Add this to see the real story
K_true = cellfun(@numel, AnglesTest);
K_AIC_music = cellfun(@numel, detectedAnglesMUSIC);
K_AIC_esprit = cellfun(@numel, detectedAnglesESPRIT);
K_cnn = cellfun(@numel, detectedAnglesNet);
K_rootmusic = cellfun(@numel, detectedAnglesRootMUSIC);

fprintf('Source number detection accuracy:\n');
fprintf('AIC + MUSIC : %.1f%%\n', 100*mean(K_AIC_music == K_true));
fprintf('AIC + ESPRIT: %.1f%%\n', 100*mean(K_AIC_esprit == K_true));
fprintf('Deep CNN    : %.1f%%\n', 100*mean(K_cnn == K_true));
fprintf('Root-MUSIC  : %.1f%%\n', 100*mean(K_rootmusic == K_true));