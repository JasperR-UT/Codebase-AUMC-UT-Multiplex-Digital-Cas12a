function outData = plotMichaelisMentenGraphpadStyle(wellNames, wellData, durationData, setNames, concentrationData, varargin)
    % plots sets of replicates from the plates with a semi-transparent margin to show the error
    %
    % outData = plotMichaelisMentenGraphpadStyle(wellNames, wellData, durationData, setNames, concentrationData, varargin):
    %   wellNames:          cell array with well coordinates
    %   wellData:           cell array  with well fluorescence datapoints
    %   durationData:       array with times corresponding to each well datapoint
    %   setNames:           cell array containing cell arrays grouping replicate well coordinates
    %   
    % oudData:  Struct containing max slopes and their times

    % Variable arguments:    
    p = inputParser;    
    addParameter(p, 'Colors', flip(winter(size(setNames,1)), 1));   % Colours used for the curves
    addParameter(p, 'Kdcl', 1);                                     % Measured parameters to convert from AFU to Ccl
    addParameter(p, 'WindowSize', 3);                               % window size used for finding max slope
    addParameter(p, 'UseInitialSlope', false);                      % use first window as slope instead of max
    addParameter(p, 'StatisticsBoxPosition', 'northwest');          % Plot position to place the fit statistics box
    addParameter(p, 'Weighted', false);                             % Weigh datapoints by variance
    addParameter(p, 'plotSetNames', true);                          % Add well name labels to datapoints

    % Parse variable arguments
    parse(p, varargin{:});    
    colors = p.Results.Colors;
    Kdcl = p.Results.Kdcl;
    windowSize = p.Results.WindowSize;
    useInitialSlope = p.Results.UseInitialSlope;    
    statisticsBoxPosition = p.Results.StatisticsBoxPosition;
    weighted = p.Results.Weighted;
    plotSetNames = p.Results.plotSetNames;

    % Convert well data  to numeric matrix
    numericWellData = cell2mat(wellData);

    % Remove missing time data
    durationData = durationData(~isnat(durationData));
    
    % Initialize fit data
    Xfit = []; 
    Yfit = [];
    Wfit = []; % Weights
   
    % Prepare slope data
    slopeTimes = NaT(1, length(concentrationData));
    slopes = zeros(1, length(concentrationData));
    slopeFluorescences = zeros(1, length(concentrationData));

    % Construct and plot fit data with concentration on the X axis and mean slope as the Y data 
    figure;
    hold on;
    % Loop over all conditions
    for i = 1:size(setNames,1)
        conditionSetNames = setNames{i};

        means = zeros(length(conditionSetNames), 1);

        % Loop over each full replicate
        for j = 1:size(conditionSetNames,2)
            replicateSetNames = conditionSetNames{j};

            % Get indices of wells in replicate set
            [~, curveIndices] = ismember(replicateSetNames, wellNames);
            
            maxSlopeIndex = 1;
    
            % Get data points to calculate the slope of
            if(useInitialSlope)
                % Use only slope of initial 
                
                % Get numeric curve data
                curveData = numericWellData(1:windowSize, curveIndices);
                
                % Convert time to minutes
                timeData = seconds(durationData(1:windowSize) - durationData(1));
    
                % Get slope at the start of each curve
                slopeData = arrayfun(@(col) polyfit(timeData, curveData(:, col), 1), ...
                    1:size(curveData, 2), 'UniformOutput', false);
                maxSlope = cellfun(@(p) p(1), slopeData);            
            else
                % Get numeric curve data
                curveData = numericWellData(:, curveIndices);   
    
                % Find the maximum slope using a moving mean
                slopeData = diff(curveData)./seconds(diff(durationData))';
                slopeDataSmooth = movmean(slopeData,windowSize,'Endpoints','discard'); % N-point running average
                [maxSlope, maxSlopeIndex] = max(slopeDataSmooth);
            end

            % Convert fluorescence slope to concentration slope if conversion parameters provided
            maxSlope = 1/Kdcl * maxSlope;

            % Calculate the mean of this replicate
            means(j) = mean(maxSlope, 2, 'omitnan');

            % Plot individual datapoints
            if(plotSetNames)
                plot(concentrationData(i), maxSlope, '.', 'Color', colors(i, :));
                text(repmat(concentrationData(i), 1, length(maxSlope)), maxSlope, replicateSetNames) 
            end

            % Filter out NaN 
            maxSlope = maxSlope(~isnan(maxSlope));
    
            % Add data to fit data
            Xfit = [Xfit repmat(concentrationData(i), 1, length(maxSlope))];
            Yfit = [Yfit maxSlope];
    
            % Weigh by variance, optionally used later
            Wfit = [Wfit repmat(1/var(maxSlope), 1, length(maxSlope))];
        end

        meanData = mean(means);
        
        % Get the error of the mean of all full replicates
        seData = std(means(~isnan(means)), 0)./sqrt(length(means(~isnan(means))));
        
        % Plot errorbars for this data point
        errorbar(concentrationData(i),meanData,seData,'vertical','_','Color', colors(i, :), 'LineWidth', 2);

        % Add the slope time and index  to the output data
        slopeTimes(i) = mean(durationData(maxSlopeIndex + ceil(windowSize/2)));

        [~,slopeIndex] = min(abs(durationData-slopeTimes(i)));

        slopeTimes(i) = durationData(slopeIndex);
        slopeFluorescences(i) = mean(numericWellData(slopeIndex, curveIndices));

        slopes(i) = meanData;
    end

    % Write output data
    outData.slopes = slopes*Kdcl;
    outData.slopeTimes = slopeTimes;
    outData.slopeFluorescences = slopeFluorescences;

    % Parse fit data to structure used by fitting function (Output to CFTool)
    [xData, yData] = prepareCurveData( Xfit, Yfit );
    
    % Fittype using Michealis-Menten equation
    ft = fittype( 'V*x/(K+x)', 'independent', 'x', 'dependent', 'y' ); 
    opts = fitoptions( 'Method', 'NonlinearLeastSquares' );
    opts.Display = 'Off';
    opts.Lower = [0 0];
    opts.StartPoint = [0.317099480060861 7.25e-07];
    
    % If the argument is selected, add weights to fit datastructure
    if(weighted)
        opts.Weights = Wfit';
    end

    % Perform fit
    [fitresult, gof, fitinfo] = fit( xData, yData, ft, opts );

    %% Format the figure

    % Interpolate the figure (used to draw a gradient)
    
    x = concentrationData;
    x_original = 1:numel(x); % indices to X
    x_interp = linspace(1, numel(x), numel(x) + (numel(x) - 1) * windowSize); % interpolated indices
    x = interp1(x_original, x, x_interp, 'linear');
    
    % Abuse surf function to draw gradient
    y = feval(fitresult, x);
    z = 1:length(x);
    surf([x(:) x(:)], [y(:) y(:)], [z(:) z(:)], ...  % Reshape and replicate data
         'FaceColor', 'none', ...    % Don't bother filling faces with color
         'EdgeColor', 'interp', ...  % Use interpolated color for edges
         'LineWidth', 2);   
    colormap(colors);
    
    hold off;
    
    % If conversion parameters are supplied, convert from AFU to Ccl
    if(any(strcmp(p.UsingDefaults,'Kdcl')))
        ylabel('Fluorescence Intensity Derivative (a.u.)');
    else
        ylabel('Cleaved reporter concentration [nM/s]');
    end
    
    % Format plot
    xlim("padded")
    ylim("padded")
    
    % Add statistics box
    gofText = {...
        ['SSE: ', num2str(gof.sse)], ...
        ['RSquare: ', num2str(gof.rsquare)], ...
        ['Dfe: ', num2str(gof.dfe)], ...
        ['RMSE: ', num2str(gof.rmse)]};
    
    % Extract equation and parameter values
    eqn = formula(fitresult);
    paramNames = coeffnames(fitresult);
    paramValues = coeffvalues(fitresult);
    
    % Prep text with equation and parameter for textbox
    eqnText = ['Fit Equation: ', eqn];
    for i = 1:length(paramNames)
        eqnText = [eqnText, sprintf('\n%s: %.2f', paramNames{i}, paramValues(i))];
    end
    
    % Position boxes
    if(strcmp(statisticsBoxPosition, 'northwest'))
        % Add equation annotation
        eqnBox = annotation('textbox', [0.15 0.75 .3 .15], ...
                   'String', eqnText, ...
                   'BackgroundColor', 'w', ...
                   'FontWeight','bold');
    
        % Add GOF annotation
        gofBox = annotation('textbox', [0.15 0.55 .3 .2], ...
                   'String', gofText, ...
                   'BackgroundColor', 'w', ...
                   'FontWeight','bold');
    elseif(strcmp(statisticsBoxPosition, 'southeast'))
        % Add equation annotation
        eqnBox = annotation('textbox', [0.58 0.39 .3 .15], ...
                   'String', eqnText, ...
                   'BackgroundColor', 'w', ...
                   'FontWeight','bold');
    
        % Add GOF annotation
        gofBox = annotation('textbox', [0.58 0.17 .3 .2], ...
                   'String', gofText, ...
                   'BackgroundColor', 'w', ...
                   'FontWeight','bold');
    else
        error('The only supported statistics box positions are northwest and southeast');
    end
end