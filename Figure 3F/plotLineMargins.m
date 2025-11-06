function plotLineMargins(X, Y, varargin)
    % Plot a set of lines with their visualised mean
    %
    % lotLineMarginsIndividual(X, Y, varargin)
    %   X: X data shared by the lines
    %   Y: Y matrix with the Y data for the set of lines

    % Variable arguments
    p = inputParser;
    addParameter(p, 'LineWidth', 2);    % Width of the plotted lines
    addParameter(p, 'Color', [0 0 0]);  % Colour of the plotted lines
    addParameter(p, 'FaceAlpha', 0.5);  % Transparency of the are used to visualise the error
    addParameter(p, 'LineStyle', '-');  % LineStyle of the plotted lines
    addParameter(p, 'UseBox', false);   % Use a box instead of an area to visualise the error
    addParameter(p, 'Marker', []);      % Marker symbol used for datapoints
    addParameter(p, 'MinMax', false);   % Use min/max value instead of std for area
    
    % Extract parsed values
    parse(p, varargin{:});
    lineWidth = p.Results.LineWidth;
    color = p.Results.Color;
    faceAlpha = p.Results.FaceAlpha;
    lineStyle = p.Results.LineStyle;
    UseBox = p.Results.UseBox;
    Marker = p.Results.Marker;
    MinMax = p.Results.MinMax;

    % Calculate the mean ignoring erroneous values
    Y(Y == -1) = NaN;
    mean_y = mean(Y, 1, 'omitnan');
    
    % Calculate the error ignoring NaN values
    if MinMax
        neg = mean_y - min(Y, [], 1, 'omitnan');
        pos = max(Y, [], 1, 'omitnan') - mean_y;
    else
        std_y = std(Y, 0, 1, 'omitnan');
        neg = std_y;
        pos = std_y;
    end

    % Filter NaN further
    mean_y = mean_y(~isnan(mean_y));

    neg = neg(~isnan(neg));
    pos = pos(~isnan(pos));

    X_fil = X(~isnan(mean_y));

    % Fill area around mean curve
    hold on;
       
    % Plot mean curve
    if ~isempty(Marker)
        plot(X_fil, mean_y, 'Color', color, 'LineWidth', lineWidth, 'LineStyle', lineStyle, 'Marker', Marker, 'MarkerEdgeColor',color,'MarkerFaceColor',color);
    else
        plot(X_fil, mean_y, 'Color', color, 'LineWidth', lineWidth, 'LineStyle', lineStyle);
    end

    % Plot error
    if UseBox
        % Visualise boxes using error
        errorbar(X_fil, mean_y, neg, pos, 'LineWidth', lineWidth, 'Color', color);
    else
        % Visualise error using transparent filled area
        fill([X_fil, fliplr(X_fil)], [mean_y fliplr(mean_y)] + [pos, -fliplr(neg)], color, 'FaceAlpha', faceAlpha, 'EdgeColor', 'none');
    end
end