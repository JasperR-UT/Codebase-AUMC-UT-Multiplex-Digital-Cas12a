function plotPlateReplicates(wellNames, wellData, durationData, setNames, varargin)
    % plots sets of replicates from the plates with a semi-transparent margin to show the error
    %
    % fitFluorescence(wellNames, wellData, durationData, setNames, concentrationData, varargin):
    %   wellNames:          cell array with well coordinates
    %   wellData:           cell array  with well fluorescence datapoints
    %   durationData:       array with times corresponding to each well datapoint
    %   setNames:           cell array containing cell arrays grouping replicate well coordinates
    %   
    
    % Variable arguments
    p = inputParser;
    
    addParameter(p, 'Colors', flip(winter(size(setNames,1)), 1));   % Colours used for the curves
    addParameter(p, 'Kdcl', 1);                                     % Measured parameters to convert from AFU to Ccl
    addParameter(p, 'Fucl', 0);                                     % Measured parameters to convert from AFU to Ccl
    addParameter(p, 'DashLast', true);                              % Use a dashed line for the last set (e.g. NTC)
    addParameter(p, 'UseBox', false);                               % Draw error boxes
    addParameter(p, 'Markers', {});                                 % Array with marker shapes for each set
    addParameter(p, 'MinMax', true);                                % Use min/max replicate as margin instead of error
    parse(p, varargin{:});

    % Parse variable arguments
    colors = p.Results.Colors;
    Kdcl = p.Results.Kdcl;
    Fucl = p.Results.Fucl;
    DashLast = p.Results.DashLast;
    UseBox = p.Results.UseBox;
    Markers = p.Results.Markers;
    MinMax = p.Results.MinMax;

    % Convert cell array to numeric matrix
    numericWellData = cell2mat(wellData);

    % If conversion parameters are supplied, convert fluorescence to
    % concentration uncleaved reporter
    if(~any(strcmp(p.UsingDefaults,'Kdcl')) && ~any(strcmp(p.UsingDefaults,'Fucl')))
        numericWellData = (numericWellData - Fucl)./Kdcl;
    elseif(~any(strcmp(p.UsingDefaults,'Kdcl')) || ~any(strcmp(p.UsingDefaults,'Fucl')))
        warning('Conversion to concentration not possible - Only one of Kdcl and Fucl supplied')
    end

    % Filter duration data and convert to minutes
    durationData = minutes(durationData(~isnat(durationData)) - durationData(1));

    % Default markers
    if(isempty(Markers)) 
        Markers = cell(1, size(setNames,1));
    end

    % Plot each set in figure
    hold on;
    for i = 1:size(setNames,1)

        % Get curve data
        setName = setNames{i};
        setName = [setName{:}]; % flatten replicates
        [~, curveIndices] = ismember(setName, wellNames);
        
        % Plot curves
        if(i == length(setNames) && DashLast)
            % Make last line dashed (for NTC, for instance)
            plotLineMargins(durationData, numericWellData(:, curveIndices)', 'Color', colors(i, :), 'LineStyle', '--', 'UseBox', UseBox,  'Marker', Markers{i}, 'MinMax', MinMax);
        else
            plotLineMargins(durationData, numericWellData(:, curveIndices)', 'Color', colors(i, :), 'UseBox', UseBox,  'Marker', Markers{i}, 'MinMax', MinMax);
        end
    end
    hold off;

    % Format plot
    xlim('tight');

    xlabel('Time (minutes)');

    % Choose y label whether or not conversion parameters are supplied
    if(any(strcmp(p.UsingDefaults,'Kdcl')) && any(strcmp(p.UsingDefaults,'Fucl')))
        ylabel('Fluorescence Intensity (a.u.)');
    else
        ylabel('Cleaved reporter concentration [nM]');
    end

end