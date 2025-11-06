function plotMichaelisMentenSlopes(durationData, outData, ax, varargin)
    % Adds lines to visualise the slopes sampled to generate a michaelis menten plot in the underlying data 
    %
    % fitFluorescence(wellNames, wellData, durationData, setNames, concentrationData, varargin):
    %   durationData:   array with times corresponding to well datapoints
    %   outData:        data output to plotting the michealis menten
    %   ax:             axes on which to add the slopes
    %   
    
    % Variable arguments
    p = inputParser;
    addParameter(p, 'Color', [1,1,1]);  % Colors for the curves
    addParameter(p, 'Kdcl', 1);         % Measured parameters to convert from AFU to Ccl
    addParameter(p, 'Fucl', 0);         % Measured parameters to convert from AFU to Ccl       

    % Parse variable arguments
    parse(p, varargin{:});

    Kdcl = p.Results.Kdcl;
    Fucl = p.Results.Fucl;
    Color = p.Results.Color;

    % Extract data from the struct
    slopes = outData.slopes*60; % Slope in flu/s - X axis is in per minute 
    slopeTimes = minutes(outData.slopeTimes - durationData(1));
    slopeFluorescences = outData.slopeFluorescences;

    % If conversion parameters are supplied, convert fluorescence to
    % concentration uncleaved reporter
    if(~any(strcmp(p.UsingDefaults,'Kdcl')) && ~any(strcmp(p.UsingDefaults,'Fucl')))
        slopeFluorescences = (slopeFluorescences - Fucl)./Kdcl;
        slopes = slopes./Kdcl;
    end

    % Define the length of the line segments (adjust as needed)
    segmentLength = 3; % Example length

    % Preallocate arrays for the line segment endpoints
    xStart = zeros(size(slopes));
    xEnd = zeros(size(slopes));
    yStart = zeros(size(slopes));
    yEnd = zeros(size(slopes));

    % Calculate the start and end points for each line segment
    for i = 1:length(slopes)
        % Center point
        xCenter = slopeTimes(i);
        yCenter = slopeFluorescences(i);
        
        % Calculate half segment length projections on x and y axes
        halfLength = segmentLength / 2;
        % dx = halfLength / sqrt(1 + slopes(i)^2);
        dx = halfLength;

        xStart(i) = max(0, xCenter - dx);
        xEnd(i) = xCenter + dx;
        
        % Define start and end points
        yStart(i) = yCenter + slopes(i)*(xStart(i)-xCenter);
        yEnd(i) = yCenter + slopes(i)*(xEnd(i)-xCenter);
    end

    % Plot the line segments
    hold(ax, 'on');
    set(ax,'defaultLegendAutoUpdate','off')

    % Optionally, plot the center points
    plot(ax, slopeTimes, slopeFluorescences, 'o','DisplayName','Point of max slope','Color', Color, 'MarkerEdgeColor', Color, 'MarkerFaceColor', Color, 'MarkerSize', 4);
