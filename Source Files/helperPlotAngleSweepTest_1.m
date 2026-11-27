function helperPlotAngleSweepTest_1(AnglesTest, detectedAnglesMUSIC, detectedAnglesNet, detectedAnglesESPRIT, detectedAnglesRootMUSIC)
% This function is only intended to support this example. It may be changed
% or removed in a future release.
    nAnglePairs = length(AnglesTest);
    colors = lines(2);
   
    figure(Position=[0 0 4200 1000])
    tiledlayout(4,2)
   
    % ==================== MUSIC ====================
    nexttile
    scatter(1:nAnglePairs,cellfun(@(x)x(1),AnglesTest),[],colors(1,:),".")
    hold on
    scatter(1:nAnglePairs,cellfun(@(x)x(1),detectedAnglesMUSIC),[],colors(1,:),"x")
    scatter(1:nAnglePairs,cellfun(@(x)x(2),AnglesTest),[],colors(2,:), ".")
    scatter(1:nAnglePairs,cellfun(@(x)x(2),detectedAnglesMUSIC),[],colors(2,:),"x")
    hold off
    legend({"$\theta_1$ (Ground Truth)" ...
        "$\hat{\theta}_1$ (Estimated)" ...
        "$\theta_2$ (Ground Truth)" ...
        "$\hat{\theta}_2$ (Estimated)"}, ...
        Location="best",Interpreter="latex",NumColumns=2);
    xlabel("Sample Index")
    ylabel("DoA [degrees]")
    title(["Detected Angles vs Ground Truth","MUSIC Estimator"])
    grid on
    box on
    ylim([-90,90])
   
    nexttile
    hold on
    scatter(1:nAnglePairs,cellfun(@(x,y)abs(x(1)-y(1)),AnglesTest,detectedAnglesMUSIC),[], colors(1,:),".")
    scatter(1:nAnglePairs,cellfun(@(x,y)abs(x(2)-y(2)),AnglesTest,detectedAnglesMUSIC),[], colors(2,:),".")
    hold off
    legend({"\theta_1 Error" "\theta_2 Error"},Location="best")
    xlabel("Sample Index")
    ylabel("Error [degrees]")
    title("Detection Errors")
    yscale("log")
    ylim([1e-2,1e3])
    grid on
    box on
   
    % ==================== Deep Network ====================
    nexttile
    hold on;
    scatter(1:nAnglePairs, cellfun(@(x) x(1), AnglesTest), [], colors(1,:), ".")
    scatter(1:nAnglePairs, cellfun(@(x) x(1), detectedAnglesNet), [], colors(1,:), "x")
    scatter(1:nAnglePairs, cellfun(@(x) x(2), AnglesTest), [], colors(2,:), ".")
    scatter(1:nAnglePairs, cellfun(@(x) x(2), detectedAnglesNet), [], colors(2,:), "x")
    hold off;
    legend({"$\theta_1$ (Ground Truth)" "$\hat{\theta}_1$ (Estimated)" "$\theta_{2}$ (Ground Truth)" "$\hat{\theta}_2$ (Estimated)"}, ...
        Location="best",Interpreter="latex", NumColumns=2)
    xlabel("Sample Index")
    ylabel("DoA [degrees]")
    title(["Detected Angles vs Ground Truth","deepDOAEstimator"])
    grid on
    box on
    ylim([-90,90])
   
    nexttile
    hold on
    scatter(1:nAnglePairs, cellfun(@(x,y)abs(x(1)-y(1)),AnglesTest,detectedAnglesNet), [], colors(1,:),".")
    scatter(1:nAnglePairs, cellfun(@(x,y)abs(x(2)-y(2)),AnglesTest,detectedAnglesNet), [], colors(2,:),".")
    hold off
    legend({"\theta_1 Error" "\theta_2 Error"},Location="best")
    xlabel("Sample Index")
    ylabel("Error [degrees]")
    title("Detection Errors")
    yscale("log")
    ylim([1e-2,1e3])
    grid on
    box on

    % ==================== ESPRIT ====================
    nexttile
    hold on
    scatter(1:nAnglePairs, cellfun(@(x) x(1), AnglesTest), [], colors(1,:), ".")
    scatter(1:nAnglePairs, cellfun(@(x) x(1), detectedAnglesESPRIT), [], colors(1,:), "x")
    scatter(1:nAnglePairs, cellfun(@(x) x(2), AnglesTest), [], colors(2,:), ".")
    scatter(1:nAnglePairs, cellfun(@(x) x(2), detectedAnglesESPRIT), [], colors(2,:), "x")
    hold off
    legend({"$\theta_1$ (Ground Truth)" "$\hat{\theta}_1$ (Estimated)" "$\theta_2$ (Ground Truth)" "$\hat{\theta}_2$ (Estimated)"}, ...
        Location="best",Interpreter="latex", NumColumns=2)
    xlabel("Sample Index")
    ylabel("DoA [degrees]")
    title(["Detected Angles vs Ground Truth","ESPRIT Estimator"])
    grid on
    box on
    ylim([-90,90])
   
    nexttile
    hold on
    scatter(1:nAnglePairs, cellfun(@(x,y)abs(x(1)-y(1)),AnglesTest,detectedAnglesESPRIT), [], colors(1,:),".")
    scatter(1:nAnglePairs, cellfun(@(x,y)abs(x(2)-y(2)),AnglesTest,detectedAnglesESPRIT), [], colors(2,:),".")
    hold off
    legend({"\theta_1 Error" "\theta_2 Error"},Location="best")
    xlabel("Sample Index")
    ylabel("Error [degrees]")
    title("Detection Errors")
    yscale("log")
    ylim([1e-2,1e3])
    grid on
    box on

% ==================== RootMUSIC ====================
    nexttile
    hold on
    scatter(1:nAnglePairs, cellfun(@(x) x(1), AnglesTest), [], colors(1,:), ".")
    scatter(1:nAnglePairs, cellfun(@(x) x(1), detectedAnglesRootMUSIC), [], colors(1,:), "x")
    scatter(1:nAnglePairs, cellfun(@(x) x(2), AnglesTest), [], colors(2,:), ".")
    scatter(1:nAnglePairs, cellfun(@(x) x(2), detectedAnglesRootMUSIC), [], colors(2,:), "x")
    hold off
    legend({"$\theta_1$ (Ground Truth)" "$\hat{\theta}_1$ (Estimated)" "$\theta_2$ (Ground Truth)" "$\hat{\theta}_2$ (Estimated)"}, ...
        Location="best",Interpreter="latex", NumColumns=2)
    xlabel("Sample Index")
    ylabel("DoA [degrees]")
    title(["Detected Angles vs Ground Truth","RootMUSIC Estimator"])
    grid on
    box on
    ylim([-90,90])
   
    nexttile
    hold on
    scatter(1:nAnglePairs, cellfun(@(x,y)abs(x(1)-y(1)),AnglesTest,detectedAnglesRootMUSIC), [], colors(1,:),".")
    scatter(1:nAnglePairs, cellfun(@(x,y)abs(x(2)-y(2)),AnglesTest,detectedAnglesRootMUSIC), [], colors(2,:),".")
    hold off
    legend({"\theta_1 Error" "\theta_2 Error"},Location="best")
    xlabel("Sample Index")
    ylabel("Error [degrees]")
    title("Detection Errors")
    yscale("log")
    ylim([1e-2,1e3])
    grid on
    box on

end