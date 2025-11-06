function formatPlotGraphpad()
    % formatPlotGraphpad: Formats the current axes (gca) to resemble GraphPad style:
    % - Bold axes and ticks
    % - Transparent background
    % - Black ticks and labels
    % - Ticks directed outward
    % - Legend outside the plot area with figure marker

    % Get current axes
    ax = gca;

    % Bold axes and ticks
    ax.FontWeight = 'bold';
    ax.LineWidth = 2;

    % Set ticks on the outside
    ax.TickDir = 'out';

    % Remove gridlines (optional for a cleaner look)
    ax.XGrid = 'off';
    ax.YGrid = 'off';

    % Make all ticks, labels, and axes black
    ax.XColor = [0, 0, 0];
    ax.YColor = [0, 0, 0];
    ax.FontSize = 12; % Set a default font size (adjust as needed)

    % Adjust box property
    ax.Box = 'off';

    % Position legend outside plot area on the right
    lgd = findobj(gcf, 'Type', 'legend'); 
    if ~isempty(lgd) &&  ~isempty(lgd.String)
        % Place legend on the outside to the right
        lgd.Location = 'northeastoutside';

        % Set legend markers as figure shapes with lines
        lgd.Box = 'off';
        lgd.FontSize = 11;
        lgd.TextColor = [0, 0, 0];
        lgd.ItemTokenSize = [20, 10];
    end

    % Adjust colour
    set(gcf, 'Color', [1, 1,1]);

    % Find and format all text boxes and adjust their properties
    allTextObjects = findall(ax, 'Type', 'text');
    for k = 1:length(allTextObjects)
        txtObj = allTextObjects(k);
        if isprop(txtObj, 'EdgeColor') && isprop(txtObj, 'LineWidth')
            txtObj.EdgeColor = 'none';   % Remove box edge (transparent)
            txtObj.LineWidth = 1.5;      % Set line width if needed
        end
    end

    % Find all annotation objects in the current figure
    annotationObjects = findall(gcf, 'Type', 'annotation');
    
    % Redraw to ensure updates are visible
    drawnow;
end
