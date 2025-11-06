function distributionData = analyseDropletFluorescence(processedStructArray)
    % Function to process images paired with detected droplet data to quantify their fluorescence, 
    % Displaying the images to confirm the annotation is appropriate. Fluorescence data is based
    % on the raw image data.
    % 
    % processedStructArray: A 1xN struct array with annotated figure data 
    %
    % distributionData: A 1xN struct array with annotated figure data and fluorescence data
    %

    % Create the main figure and layout
    fig = uifigure('Name', 'Droplet Fluorescence Analysis', 'Position', [100, 100, 1200, 600]);
    mainGrid = uigridlayout(fig, [1, 2]);
    mainGrid.ColumnWidth = {'2x', '1x'};
    
    % Create axes for image display
    imgAx = uiaxes(mainGrid);
    imgAx.Layout.Row = 1;
    imgAx.Layout.Column = 1;
    title(imgAx, 'Image with Detected Droplets');
    
    % Configure the axis to center the image
    hold(imgAx, 'on');
    axis(imgAx, 'image'); % Keep aspect ratio of the image
    imgAx.XTick = [];     % Remove X ticks
    imgAx.YTick = [];     % Remove Y ticks
    imgAx.XColor = 'none'; % Hide X axis line
    imgAx.YColor = 'none'; % Hide Y axis line

    % Grid for the histogram and UI
    rightGrid = uigridlayout(mainGrid, [2, 1]);
    rightGrid.RowHeight = {'5x', '1x'};
    rightGrid.Layout.Row = 1;
    rightGrid.Layout.Column = 2;

    % Create axes for histogram display
    histAx = uiaxes(rightGrid);
    histAx.Layout.Row = 1;
    histAx.Layout.Column = 1;

    % Set up fluorescence distribution histogram
    title(histAx, 'Fluorescence Intensity Histogram', 'FontWeight', 'bold');
    xlabel(histAx, 'Mean Fluorescence', 'FontWeight', 'bold');
    ylabel(histAx, 'Frequency', 'FontWeight', 'bold');
    
    set(histAx, 'Color', 'none', ...                % Transparent background
        'GridLineStyle', 'none', ...               % No gridlines
        'Box', 'off', ...                          % No box around the plot
        'TickDir', 'out', ...                      % Ticks outside
        'LineWidth', 1.5, ...                      % Bold axes
        'FontWeight', 'bold');                     % Bold font for tick labels

    % Create panel for control buttons and feedback
    controlPanel = uipanel(rightGrid, 'Title', 'Controls');
    controlPanel.Layout.Row = 2;
    controlPanel.Layout.Column = 1;
    controlGrid = uigridlayout(controlPanel, [1, 2]);
    controlGrid.ColumnWidth = {'1x', '1x'};
    
    % Add Continue button
    continueBtn = uibutton(controlGrid, 'Text', 'Continue', 'ButtonPushedFcn', @(~, ~) uiresume(fig));
    continueBtn.Layout.Row = 1;
    continueBtn.Layout.Column = 1;
    
    % Add feedback label
    processFeedbackLabel = uilabel(controlGrid, 'Text', 'Welcome! Select a background area.', ...
        'HorizontalAlignment', 'left', 'FontColor', 0.3 * [1 1 1]);
    processFeedbackLabel.Layout.Row = 1;
    processFeedbackLabel.Layout.Column = 2;
    
    % Feedback update function
    function processFeedback(text)
        processFeedbackLabel.Text = text;
        drawnow;
    end

    % Expected statistics for our measured distribution - 
    % WARNING: this is temporarily hardcoded
    targetPercentages = getTargetPercentages(22, 15, 0.000405948177663818, 5);

    % Initialize variables
    allFluorescence = [];
    relativeFluorescence = [];
    imageIndices = [];
    imageMeans = [];
    
    % Prompt user to select a background region on the first image

    % Minimal pre-processing
    firstImage = imread(processedStructArray(1).image);
    firstImage = double(rgb2gray(firstImage)) / 255;

    % Display processed image
    imshow(firstImage, 'Parent', imgAx);
    title(imgAx, 'Select Background Area');
    processFeedback('Select a rectangular background area...');

    % Await user input
    rect = drawrectangle(imgAx);
    wait(rect);

    % Calculate and store background fluorescence
    backgroundMask = createMask(rect);
    background = mean(firstImage(backgroundMask), 'all');
    
    % Loop through each image struct and display the detected fluorescence
    for i = 1:numel(processedStructArray)
        % Update feedback
        processFeedback(sprintf('Processing image %d of %d...', i, numel(processedStructArray)));

        % Load the image in grayscale
        data = processedStructArray(i);
        image = double(rgb2gray(imread(data.image))) / 255;
        
        % Subtract background
        image = image - background;
        
        % Extract droplet information
        centers = data.Droplets.Centers;
        radii = data.Droplets.Radii;
        
        % Calculate fluorescence for each droplet
        [xgrid, ygrid] = meshgrid(1:size(image, 2), 1:size(image, 1));
        dropletFluorescence = zeros(1, length(radii));

        for n = 1:length(radii)
            % Mask the center of the droplet
            % WARNING: the half radius is currently hardcoded
            mask = ((xgrid - centers(n, 1)).^2 + (ygrid - centers(n, 2)).^2) <= (0.5*radii(n)).^2;

            % Use mean to compensate for the area
            dropletFluorescence(n) = mean(image(mask), 'all');
        end

        % Determine the 
        imageMean = mean(dropletFluorescence);
        relativeFluorescence = [relativeFluorescence dropletFluorescence./imageMean]; %#ok<AGROW>
        
        imageIndices = [imageIndices length(allFluorescence) + 1]; %#ok<AGROW>
        imageMeans = [imageMeans imageMean]; %#ok<AGROW>

        % Store fluorescence data
        allFluorescence = [allFluorescence, dropletFluorescence]; %#ok<AGROW>
        
        % Plot the image with detected droplets. Contrast is enhanced here for displaying only    
        imshow(imlocalbrighten(image, 0.8), 'Parent', imgAx);
        hold(imgAx, 'on');
        viscircles(imgAx, centers, radii, ...
            'EdgeColor', 'r', ...  % Red color
            'LineWidth', 1);       % Thin line
        hold(imgAx, 'off');
        title(imgAx, sprintf('Image %d of %d', i, numel(processedStructArray)));
        
        % Plot histogram of fluorescence
        histogram(histAx, allFluorescence, 40, 'FaceColor', [0 192 0]./255, 'EdgeColor', 'none'); 

        % Adjust vertical lines comparing to statistics 
        sortedFluorescence = sort(allFluorescence,2,'descend');
        numDroplets = length(sortedFluorescence);
        for k = 1:length(targetPercentages)
            threshold = sortedFluorescence(round(targetPercentages(k) * numDroplets));
            xline(histAx, threshold, '--k', num2str(k) + "+ Targets", 'LineWidth', 1.5);            
        end
    
        % Update feedback
        processFeedback(sprintf('Completed processing of image %d of %d.', i, numel(processedStructArray)));
        
        % Wait for user confirmation before proceeding next imae
        uiwait(fig);
    end
    
    % Store analysed fluorescence in output struct
    distributionData = struct;
    distributionData.fluorescenceData = allFluorescence;
    distributionData.meanSubtractedFluorescenceData = relativeFluorescence;
    distributionData.imageIndices = imageIndices;
    distributionData.imageMeans = imageMeans;
    
    % Save distribution data
    saveFileName = "distributionData " + datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".mat";
    disp("All images processed, data saved as " + saveFileName);
    save(saveFileName, "distributionData");
    
    %% Export histogram 

    % Create a new figure
    hFig = figure;
    
    % Create new axes in the figure
    newAx = axes(hFig);
    
    % Copy properties and content from UIAxes to regular axes
    copyobj(allchild(histAx), newAx); % Copy all child objects (plots, lines, etc.)
    newAx.XLim = histAx.XLim; % Copy limits
    newAx.YLim = histAx.YLim;
    newAx.XLabel.String = histAx.XLabel.String; % Copy labels
    newAx.YLabel.String = histAx.YLabel.String;
    newAx.Title.String = histAx.Title.String; % Copy title
    
    % Save histogram
    saveFileName = "distributionPlot " + datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".fig";
    savefig(hFig, saveFileName);
    close(hFig);

    % Final feedback
    processFeedback('Analysis complete. You may close the application.');

    % Helper function to model the statistics of poisson distributed target over droplet
    function percentages = getTargetPercentages(dropletHeight, chipHeight, concentration, maxTargets)
        % Calculate cumulative target percentages for a range of target counts in droplets.
        %
        % Parameters:
        %   dropletHeight - Height of the droplet in micrometers (scalar)
        %   chipHeight - Height of the chip in micrometers (scalar)
        %   concentration - Concentration in nM (scalar)
        %   maxTargets - Maximum number of targets to calculate (integer)
        %
        % Returns:
        %   percentages - Array of cumulative probabilities for [1+, 2+, ..., maxTargets+]
        
        % Constants
        NA = 6.022e23; % Avogadro's number
        
        % Calculate droplet volume
        if dropletHeight <= chipHeight
            volume_fL = (4/3) * pi * (dropletHeight / 2)^3; % Spherical volume
        else
            volume_fL = (pi / 12) * (16 * (dropletHeight / 2)^3 - ...
                (2 * (dropletHeight / 2) - chipHeight)^2 * ...
                (4 * (dropletHeight / 2) + chipHeight)); % Modified volume
        end
        
        % Calculate lambda (average number of targets per droplet)
        lambda = volume_fL/1e15*concentration*1e-9*NA;
        
        % Initialize percentages array
        percentages = zeros(1, maxTargets);
        
        % Calculate cumulative probabilities
        for k = 1:maxTargets
            percentages(k) = 1 - poisscdf(k - 1, lambda); % k+ targets
        end
    end
end
