% Unused

function fitFluorescence(wellNames, wellData, durationData, setNames, concentrationData, varargin)
    % Function to fit welldata for a michaelis menten experiment to the michaelis menten equation
    % The result is plotted in a figure including a statistics box
    %
    % fitFluorescence(wellNames, wellData, durationData, setNames, concentrationData, varargin):
    %   wellNames:          cell array with well coordinates
    %   wellData:           cell array  with well fluorescence datapoints
    %   durationData:       array with times corresponding to each well datapoint
    %   setNames:           cell array containing cell arrays grouping replicate well coordinates
    %   concentrationData:  substrate concentration for each replicate
    %

    % variable arguments
    p = inputParser;
    addParameter(p, 'Colors', flip(winter(size(setNames,1)), 1));   % Colours used for the curves
    addParameter(p, 'UseInitialFluorescence', false);               % use first window as slope instead of max
    addParameter(p, 'StatisticsBoxPosition', 'northwest');          % Position of the statistics box
    addParameter(p, 'PlotSetNames', true);                          % Add text labels for the data points
    addParameter(p, 'Weighted', false);                             % Weigh fit by magnitude
    addParameter(p, 'InterpolationDensity', 5);                     % Density of interpolation used in fit
    addParameter(p, 'SubtractBackground', true);                    % Remove background (concentrationData = 0)

    % Parse variable arguments
    parse(p, varargin{:});
    
    colors = p.Results.Colors;
    useInitialFluorescence = p.Results.UseInitialFluorescence;    
    statisticsBoxPosition = p.Results.StatisticsBoxPosition;
    plotSetNames = p.Results.PlotSetNames;
    interpolationDensity = p.Results.InterpolationDensity;
    weighted = p.Results.Weighted;
    subtractBackground = p.Results.SubtractBackground;


    % Convert well data  to numeric matrix
    numericWellData = cell2mat(wellData);

    % Remove missing time data
    durationData = durationData(~isnat(durationData));
    
    % Initialize fit data
    Xfit = []; 
    Yfit = [];
    Wfit = []; % Weights
    
    % Get background
    background = 0;

    
    if(subtractBackground)
        backgroundIndex = find(concentrationData == 0);
        backgroundSetNames = setNames{backgroundIndex};
        backgroundSetNames = [backgroundSetNames{:}]; % flatten
        [~, curveIndices] = ismember(backgroundSetNames, wellNames);

        % Get data points to calculate the slope of
        if(useInitialFluorescence)
            % Select the first datapoint for each replicate
            fluorescence =  numericWellData(1, curveIndices);      
        else
            % select the complete data 
            fluorescence =  mean(numericWellData(:, curveIndices), 1, 'omitNaN');
        end

        background = mean(fluorescence, 2, 'omitnan');

        disp("background: " + num2str(background))
    end

    % Construct fit data with concentration on the X axis and mean slope as the Y data 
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
            if(useInitialFluorescence)
                % Select the first datapoint for each replicate
                fluorescence =  numericWellData(1, curveIndices);      
            else
                % select the complete data 
                fluorescence =  mean(numericWellData(:, curveIndices), 1, 'omitNaN');
            end

            if(subtractBackground)
                fluorescence = fluorescence - background;
            end

            % Calculate the mean of this replicate
            means(j) = mean(fluorescence, 2, 'omitnan');

            % Plot individual datapoints
            if(plotSetNames)
                plot(concentrationData(i), fluorescence, '.', 'Color', colors(i, :));
                text(repmat(concentrationData(i), 1, length(fluorescence)), fluorescence, replicateSetNames) 
            end

            % Filter out NaN 
            fluorescence = fluorescence(~isnan(fluorescence));
    
            % Add filtered data to the fit data
            Xfit = [Xfit repmat(concentrationData(i), 1, length(fluorescence))];
            Yfit = [Yfit fluorescence];
    
            % Weigh by variance
            Wfit = [Wfit repmat(1/var(fluorescence), 1, length(fluorescence))];
        end

        % Get the error of the mean of all full replicates
        meanData = mean(means);
        seData = std(means(~isnan(means)), 0)./sqrt(length(means(~isnan(means))));
        
        % Plot errorbars for this data point
        errorbar(concentrationData(i),meanData,seData,'vertical','_','Color', colors(i, :), 'LineWidth', 2);
    end

    % parse fit data to structure used by fitting function (Output of CFTool) 
    [xData, yData] = prepareCurveData( Xfit, Yfit );

    % Linear fit
    if(subtractBackground)
        ft = fittype( 'a*x', 'independent', 'x', 'dependent', 'y' ); 
    else
        ft = fittype( 'a*x + b', 'independent', 'x', 'dependent', 'y' ); 
    end
    opts = fitoptions( 'Method', 'linearLeastSquares' );
    
    % If the argument is selected, add weights to fit datastructure
    if(weighted)
        opts.Weights = Wfit';
    end

    % Perform fit
    [fitresult, gof, fitinfo] = fit( xData, yData, ft, opts );

    
    
    x = concentrationData;
    x_original = 1:numel(x); % indices to X
    windowSize = 5;
    x_interp = linspace(1, numel(x), numel(x) + (numel(x) - 1) * interpolationDensity); % interpolated indices
    % Interpolate Y data
    x = interp1(x_original, x, x_interp, 'linear');
    % y = polyval(fitCoefficients, concentrationValues);
    y = feval(fitresult, x);
    z = 1:length(x);
    surf([x(:) x(:)], [y(:) y(:)], [z(:) z(:)], ...  % Reshape and replicate data
         'FaceColor', 'none', ...    % Don't bother filling faces with color
         'EdgeColor', 'interp', ...  % Use interpolated color for edges
         'LineWidth', 2);   
    colormap(colors);
    
    hold off;

    xlabel('Cleaved reporter concentration [nM/s]');    
    ylabel('Fluorescence Intensity Derivative (a.u.)');
    
    xlim("padded")
    ylim("padded")
    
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
    
    % Make annotations

    if(strcmp(statisticsBoxPosition, 'northwest'))
        % Add equation annotation
        eqnBox = annotation('textbox', [0.15 0.75 .3 .15], ...
                   'String', eqnText, ...
                   'BackgroundColor', 'w');
    
        % Add GOF annotation
        gofBox = annotation('textbox', [0.15 0.55 .3 .2], ...
                   'String', gofText, ...
                   'BackgroundColor', 'w');
    elseif(strcmp(statisticsBoxPosition, 'southeast'))
        % Add equation annotation
        eqnBox = annotation('textbox', [0.58 0.35 .3 .15], ...
                   'String', eqnText, ...
                   'BackgroundColor', 'w');
    
        % Add GOF annotation
        gofBox = annotation('textbox', [0.58 0.15 .3 .2], ...
                   'String', gofText, ...
                   'BackgroundColor', 'w');
    else
        error('The only supported statistics box positions are northwest and southeast');
    end
end