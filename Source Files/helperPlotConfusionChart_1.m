function helperPlotConfusionChart_1(detectedAnglesSNRMUSIC, detectedAnglesNet, AnglesTest, detectedAnglesESPRIT, detectedAnglesRootMUSIC)
% This function is only intended to support this example. It may be changed
% or removed in a future release.
    validCategories = [1, 2];
   
    categorizeSources = @(x)(ismember(length(x), validCategories)*length(x));
   
    % === Deep Learning Estimator ===
    detectedCounts = cellfun(categorizeSources, detectedAnglesNet);
    actualCounts = cellfun(categorizeSources, AnglesTest);
   
    confusionMatrix = confusionmat(actualCounts, detectedCounts, 'Order',[0 1 2]);
   
    accuracy = sum(diag(confusionMatrix)) / sum(confusionMatrix(:));
    categories = ["Others","1","2"];
   
    figure('Position',[100 100 1200 800])
    tiledlayout(2,2)
    nexttile
    confusionchart(confusionMatrix, categories, ...
        'Title', ["Deep Estimator","Accuracy: "+accuracy*100+"%"], ...
        'RowSummary',"row-normalized", ...
        'YLabel',"True Number of Sources", ...
        'XLabel',"Predicted Number of Sources");
   
    % === MUSIC Estimator ===
    detectedCounts = cellfun(categorizeSources, detectedAnglesSNRMUSIC);
    actualCounts = cellfun(categorizeSources, AnglesTest);
   
    confusionMatrix = confusionmat(actualCounts, detectedCounts, 'Order',[0 1 2]);
   
    accuracy = sum(diag(confusionMatrix)) / sum(confusionMatrix(:));
   
    nexttile
    confusionchart(confusionMatrix, categories, ...
        'Title', ["MUSIC Estimator","Accuracy: "+accuracy*100+"%"], ...
        'RowSummary',"row-normalized", ...
        'YLabel',"True Number of Sources", ...
        'XLabel',"Predicted Number of Sources");

    % === ESPRIT Estimator ===
    detectedCounts = cellfun(categorizeSources, detectedAnglesESPRIT);
    actualCounts = cellfun(categorizeSources, AnglesTest);
   
    confusionMatrix = confusionmat(actualCounts, detectedCounts, 'Order',[0 1 2]);
   
    accuracy = sum(diag(confusionMatrix)) / sum(confusionMatrix(:));
   
    nexttile
    confusionchart(confusionMatrix, categories, ...
        'Title', ["ESPRIT Estimator","Accuracy: "+accuracy*100+"%"], ...
        'RowSummary',"row-normalized", ...
        'YLabel',"True Number of Sources", ...
        'XLabel',"Predicted Number of Sources");

    % === RootMUSIC Estimator ===
    detectedCounts = cellfun(categorizeSources, detectedAnglesRootMUSIC);
    actualCounts = cellfun(categorizeSources, AnglesTest);
   
    confusionMatrix = confusionmat(actualCounts, detectedCounts, 'Order',[0 1 2]);
   
    accuracy = sum(diag(confusionMatrix)) / sum(confusionMatrix(:));
   
    nexttile
    confusionchart(confusionMatrix, categories, ...
        'Title', ["RootMUSIC Estimator","Accuracy: "+accuracy*100+"%"], ...
        'RowSummary',"row-normalized", ...
        'YLabel',"True Number of Sources", ...
        'XLabel',"Predicted Number of Sources");
end