function distributionData = dropletDistributionComparison(inputData)
    % dropletDetection: Detect droplets in a series of images with adjustable settings.
    % imagePaths: A 1xN cell array with Paths to the images
    % Optional fields:
    %   - Path (image path for saving purposes)
    %   - Settings (initial settings for the sliders)
    %   - Droplets (previously detected droplets)
    %
    % Output:
    %   - dropletData: Updated struct array with droplet data and settings.

    % Initialize output data
    distributionData = inputData;

    currentImageIndex = 1;

    % Load first image and settings
    currentImage = [];
    preppedImage = [];
    currentLine1 = [];
    currentLine2 = [];
    currentSettings = [];
    currentDroplets = [];
    currentMask = [];

    % Create UIFigure for the GUI
    fig = uifigure('Name', 'Droplet Detection', 'Position', [100, 100, 1200, 600]);
    
    % Divide the figure into two sections: image on the left, controls on the right
    mainGrid = uigridlayout(fig, [1, 2]);
    mainGrid.ColumnWidth = {'2x', '1x'}; % 2:1 ratio for the figure and the control panel

    % Create a panel for the graphics and mask button    
    graphicsGrid = uigridlayout(mainGrid, [2, 1]);
    graphicsGrid.RowHeight = {'6x', '1x'}; % Adjust row heights automatically

    % Create buttons below the sliders, equally spaced
    maskButtonGrid = uigridlayout(graphicsGrid, [1, 4]);
    maskButtonGrid.Layout.Column = 1;
    maskButtonGrid.Layout.Row = 2;
    maskButtonGrid.ColumnWidth = {'1x', '2x', '2x', '5x', '1x'}; % Adjust row heights automatically

    % "Detect" button
    maskButton = uibutton(maskButtonGrid, 'Text', 'Toggle Mask Drawing', ...
             'ButtonPushedFcn', @toggleDrawing);
    maskButton.Layout.Column = 2;

    % Variables to manage mask drawing
    drawing = false;          % Flag for drawing
    eraseMode = false;        % Flag for erasing (right-click)
    mask = [];                % The mask array
    maskOverlay = [];         % Image handle for mask overlay
    drawRadius = 5;           % Radius for drawing
    maskFactor = 16;           % Downscaling factor for mask resolution

    % 
    label = uilabel(maskButtonGrid, 'Text', 'Drawing Radius', ...
            'HorizontalAlignment', 'center', ...
            'Tag', ['Drawing Radius' '_label']); % Add a tag for reference
    label.Layout.Column = 3;
    label.Layout.Row = 1;

    % Slider
    drawRadiusSlider = uislider(maskButtonGrid, ...
                              'Limits', [1 20], ...
                              'Value', 4, ...
                              'MajorTicks', linspace(1, 20, 5), ...
                              'MinorTicks', [], ...
                              'ValueChangedFcn', @updateDrawRadius);
    drawRadiusSlider.FontSize = 10; % Explicitly set FontSize to prevent tick vanishing
    drawRadiusSlider.Layout.Column = 4;
    drawRadiusSlider.Layout.Row = 1;

    % Create axes for the image display on the left
    imgAx = uiaxes(graphicsGrid);
    imgAx.Layout.Row = 1;
    imgAx.Layout.Column = 1;

    % Configure the axis to center the image
    hold(imgAx, 'on');
    axis(imgAx, 'image'); % Keep aspect ratio of the image
    imgAx.XTick = [];     % Remove X ticks
    imgAx.YTick = [];     % Remove Y ticks
    imgAx.XColor = 'none'; % Hide X axis line
    imgAx.YColor = 'none'; % Hide Y axis line
    
    % Create a panel for sliders and buttons on the right
    controlPanel = uipanel(mainGrid, 'Title', 'Controls');
    controlPanel.Layout.Row = 1;
    controlPanel.Layout.Column = 2;

    % Define slider parameters
    sliders = struct();
    persistent sliderParams
    sliderParams = {
        'Downscale', [1, 5], 1, 'prep';
        'Crop', [0.1, 1], 1, 'prep'; % Crops fraction of image. Making a mask while cropped and uncropping will break mask. (guaranteed)
        'Brightness', [0, 1], 0.5, 'prep';
        'Contrast', [0, 1],  0.8, 'prep';
        'LocalBrighten', [0, 1], 1, 'prep';
        'VignetteCorrection', [0, 1], 0.75, 'prep';
        'GaussianBlur', [0, 10],  1,'prep';
        'GradientBoost', [0, 10],  0,'prep';
        'MinRadius', [5, 100], 10,'detect';
        'MaxRadius', [5, 100], 30,'detect';
        'EdgeThreshold', [0, 0.4], 0.25,'detect';
        'Sensitivity', [0.75, 1], 0.8,'detect';
        'ScaleFactor', [0.9, 2], 1,'detect'
    };
    
    sliderCount = size(sliderParams, 1);

    % Use a grid layout inside the control panel for sliders and buttons
    controlGrid = uigridlayout(controlPanel, [sliderCount + 2, 2]);
    controlGrid.RowHeight = repmat({'fit'}, 1, sliderCount + 2); % Adjust row heights automatically
    controlGrid.ColumnWidth = {'fit', '4x'}; % Adjust row heights automatically
    controlGrid.Padding = [10, 10, 10, 10];

    % Create sliders with tick marks
    for i = 1:size(sliderParams, 1)
        name = sliderParams{i, 1};
        range = sliderParams{i, 2};
        default = sliderParams{i, 3};
        category = sliderParams{i, 4};

        % sliderLayout = uigridlayout(controlGrid, [2, 1]); % Slider with label above
        % sliderLayout.Layout.Row = i;

        label = uilabel(controlGrid, 'Text', name, ...
            'HorizontalAlignment', 'center', ...
            'Tag', [name '_label']); % Add a tag for reference
        % sliderLayout.ColumnWidth = {'1x', '5x'}; % Adjust row heights automatically
        label.Layout.Column = 1;
        label.Layout.Row = i;

        % Slider
        sliders.(name) = uislider(controlGrid, ...
                                  'Limits', range, ...
                                  'Value', default, ...
                                  'MajorTicks', linspace(range(1), range(2), 5), ...
                                  'MinorTicks', [], ...
                                  'ValueChangedFcn', @(src, event) sliderCallback(src, name, category));
        sliders.(name).FontSize = 10; % Explicitly set FontSize to prevent tick vanishing
        sliders.(name).Layout.Column = 2;
        sliders.(name).Layout.Row = i;
    end

    % Buttons
    % Create buttons below the sliders, equally spaced
    buttonGrid = uigridlayout(controlGrid, [1, 3]);
    buttonGrid.Layout.Row = sliderCount + 1;
    buttonGrid.Layout.Column = [1 2];

    % "Prep" button
    prepButton = uibutton(buttonGrid, 'Text', 'Prep', ...
             'ButtonPushedFcn', @prepImage);
    prepButton.Layout.Column = 1;

    % "Detect" button
    detectButton = uibutton(buttonGrid, 'Text', 'Detect', ...
             'ButtonPushedFcn', @detectDroplets);
    detectButton.Layout.Column = 2;

    % "Apply" button
    applyButton = uibutton(buttonGrid, 'Text', 'Apply', ...
             'ButtonPushedFcn', @applyDroplets);
    applyButton.Layout.Column = 3;

    processFeedbackLabel = uilabel(controlGrid, 'Text', 'Welcome! ...', ...
            'HorizontalAlignment', 'left', ...
            'FontColor', 0.3*[1 1 1], ...
            'Tag', ['notif' '_label']); % Add a tag for reference
    processFeedbackLabel.Layout.Row = sliderCount + 2;
    processFeedbackLabel.Layout.Column = [1 2];

    loadImage();
    
    function processFeedback(text)
        processFeedbackLabel.Text = text;
        drawnow
    end

    function syncSliders()
        % Iterate over the slider parameters
        for i = 1:size(sliderParams, 1)
            name = sliderParams{i, 1};
            slider = sliders.(name);
            
            if isfield(currentSettings, name)                
                slider.Value = currentSettings.(name);
            end
        end
    end

    function sliderCallback(slider, paramName, paramCategory)    
        % Update the corresponding field in the settings structure
        currentSettings.(paramName) = slider.Value;

        if(strcmp(paramName,'Downscale'))
            slider.Value = round(slider.Value);
            currentSettings.(paramName) = slider.Value;
        end
        
        if(strcmp(paramCategory,'prep'))
           prepImage();
        end        
    end

    function settings = populateMissingSettings(settings)
        % Populate missing settings fields with defaults from sliderParams
        % sliderParams is a cell array of {fieldName, range, defaultValue}
        
        for i = 1:size(sliderParams, 1)
            fieldName = sliderParams{i, 1};
            defaultValue = sliderParams{i, 3};
            
            % Check if the field exists, add default if missing
            if ~isfield(settings, fieldName)
                settings.(fieldName) = defaultValue;
            end
        end
    end

    % Nested function to load the current image
    function loadImage()

        % Load image and lines
        currentImage = imread(inputData(currentImageIndex).image);

        if isfield(inputData(currentImageIndex), 'Mask')
            maskOverlay = inputData(currentImageIndex).Mask;
        end

        % Load settings if present
        if isfield(inputData(currentImageIndex), 'Settings') && ~isempty(inputData(currentImageIndex).Settings)
            currentSettings = inputData(currentImageIndex).Settings;
        else
            currentSettings = structfun(@(slider) slider.Value, sliders, 'UniformOutput', false);
        end

        currentSettings = populateMissingSettings(currentSettings);

        syncSliders()

        % Set sliders to the current settings
        fieldNames = fieldnames(sliders);
        for i = 1:numel(fieldNames)
            name = fieldNames{i};
            sliders.(name).Value = currentSettings.(name);
        end

        imshow(currentImage, 'Parent', imgAx);
        if(~isempty(mask))
            updateMaskDisplay(0.2);
        end
    end
    
    function prepImage(~, ~)
        preppedImage = preprocessImage(currentImage, currentSettings, ...
                                            currentLine1, currentLine2);
        
        cla(imgAx);
        imshow(preppedImage, 'Parent', imgAx);
        if(~isempty(mask))
            updateMaskDisplay(0.2);
        end
    end

    % Nested function for droplet detection
    function detectDroplets(~, ~)
        disableDrawingMode();

        processFeedback('droplet detection started');

        % Multiply with mask
        scaledMask = imresize(mask,size(preppedImage),'nearest'); % Scale up by repeating pixels

        maskedImage = scaledMask.*preppedImage;

        % Get settings from sliders
        currentSettings = structfun(@(slider) slider.Value, sliders, 'UniformOutput', false);

        % Preprocess the image
        % preprocessedImage = preprocessImage(currentImage, currentSettings, ...
        %                                     currentLine1, currentLine2);
        % preppedImage = 
        % Detect droplets
        [centers, radii] = imfindcircles(maskedImage, ...
                                         [round(currentSettings.MinRadius./currentSettings.Downscale), round(currentSettings.MaxRadius./currentSettings.Downscale)], ...
                                         'EdgeThreshold', currentSettings.EdgeThreshold, ...
                                         'Sensitivity', currentSettings.Sensitivity, ...
                                         'ObjectPolarity', 'bright');

        radii = radii*currentSettings.ScaleFactor;

        currentDroplets = struct('Centers', centers.*currentSettings.Downscale, 'Radii', radii.*currentSettings.Downscale);

        % Display results
        % hold on;
        viscircles(imgAx, centers, radii, 'EdgeColor', 'b');
        % hold off;
        processFeedback(strcat('droplet detection complete (', num2str(length(radii)), ' droplets detected)'));
    end

    % Nested function to apply droplets and move to the next image
    function applyDroplets(~, ~)
        disableDrawingMode();

        % Save current settings and droplet data
        distributionData(currentImageIndex).Settings = currentSettings;
        distributionData(currentImageIndex).Droplets = currentDroplets;
        distributionData(currentImageIndex).Mask = currentMask;

        % Move to the next image
        currentImageIndex = currentImageIndex + 1;

        if currentImageIndex > numel(inputData)
            saveFileName = "distributionData " + datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".mat";
            disp("All images processed, data saved as " + saveFileName);
            save(saveFileName, "distributionData")
            close(fig);
            return;
        end

        loadImage();
    end

    function outputImage = preprocessImage(image, settings, line1, line2)
        disableDrawingMode()

        processFeedback('preparing image...');

        image = double(rgb2gray(image))./255; 

        image = cropCentered(image, settings.Crop);
        
        % Vignette Correction)
        if(settings.VignetteCorrection > 0)     
            image = vignetteCorrect(image, settings.VignetteCorrection);
        end

        image = imlocalbrighten(image, settings.LocalBrighten);
    
        % Adjust brightness and contrast (deliberately stupidly)   
        if settings.Contrast < 1
            % Scale image around brightness down to 0
            image = (image - settings.Brightness)*2*settings.Contrast + settings.Brightness;
        else
            % B/W with brightness as threshold at 1
            image = (image - settings.Brightness)*(1+255*(2*settings.Contrast-1)) + settings.Brightness;
        end

        image = image + (2*settings.Brightness-1);

        % Clip values to the valid range [0, 1]
        image = min(max(image, 0), 1);
    
        % Apply Gaussian blur if enabled
        if settings.GaussianBlur > 0
            image = imgaussfilt(image, settings.GaussianBlur);
        end

        image = image + imgradient(image)*settings.GradientBoost;

        % Resize here - after this place less information is no problem
        image = imresize(image, 1./settings.Downscale);

        outputImage = image;

        processFeedback('image prep complete!')
    end

    function croppedImage = cropCentered(image, fraction)
        % Validate inputs
        if fraction <= 0 || fraction > 1
            error('Fraction must be in the range (0, 1].');
        end
        
        % Get the dimensions of the input image
        [rows, cols, channels] = size(image);
        
        % Calculate the new dimensions
        newRows = round(rows * fraction);
        newCols = round(cols * fraction);
        
        % Determine the top-left corner of the cropping region
        startRow = floor((rows - newRows) / 2) + 1;
        startCol = floor((cols - newCols) / 2) + 1;
        
        % Determine the bottom-right corner of the cropping region
        endRow = startRow + newRows - 1;
        endCol = startCol + newCols - 1;
        
        % Crop the image
        croppedImage = image(startRow:endRow, startCol:endCol, :);
    end

    function correctedImage = vignetteCorrect(image, factor)
        % Get the size of the image
        [m, n] = size(image);
        
        % Create meshgrid for the polynomial fitting
        [X, Y] = meshgrid(1:n, 1:m);
        
        % Fit a 2nd-degree polynomial surface to the background
        % Using built-in polyfit for each dimension separately
        pX = polyfit(1:m, mean(image, 2)', 2);
        pY = polyfit(1:n, mean(image, 1), 2);
        
        % Evaluate the fitted surface
        fittedSurface = polyval(pX, Y) + polyval(pY, X) - mean(image(:));
        
        % Subtract the fitted surface from the original image
        correctedImage = image - factor*fittedSurface;
    end

    %% Mask callbacks
    % Function to update draw radius
    function updateDrawRadius(src, ~)
        drawRadius = round(src.Value); % Update drawRadius and ensure it's an integer
    end

    % Callback for toggle button
    function toggleDrawing(~, ~)
        if strcmp(maskButton.Text, 'Toggle Mask Drawing (On)')
            % Turn off drawing
            disableDrawingMode();
        else
            % Turn on drawing
            enableDrawingMode();
        end
    end
    
    % Function to enable mask drawing mode
    function enableDrawingMode()
        maskButton.BackgroundColor = [0.8, 0.8, 0.8]; % Darker colour indicates active

        % Initialize the mask if it doesn't exist
        if isempty(mask)
            imageSize = size(get(imgAx.Children, 'CData')); % Get current image size
            mask = true(round(imageSize(1:2) ./ maskFactor));
        end
        
        updateMaskDisplay(0.5)

        % Set callbacks for mouse interaction
        fig.WindowButtonMotionFcn = @drawCallback;
        fig.WindowButtonDownFcn = @startDrawingArea;
        fig.WindowButtonUpFcn = @stopDrawingArea;
        fig.WindowKeyPressFcn = @keyPressCallback;
        fig.WindowKeyReleaseFcn = @keyReleaseCallback;
    end
    
    % Function to disable mask drawing mode
    function disableDrawingMode()
        stopDrawingArea();

        maskButton.BackgroundColor = [0.94, 0.94, 0.94]; % Default button color

        % Clear mouse interaction callbacks
        fig.WindowButtonMotionFcn = [];
        fig.WindowButtonDownFcn = [];
        fig.WindowButtonUpFcn = [];
        fig.WindowKeyPressFcn = [];
        fig.WindowKeyReleaseFcn = [];

        currentMask = maskOverlay;
    end
    
    % Function to start drawing/erasing
    function startDrawingArea(~, ~)
        % Check for left or right click)
        drawing = true;
    end
    
    % Function to stop drawing/erasing
    function stopDrawingArea(~, ~)
        drawing = false;
    end
    
    % Function to handle drawing/erasing while moving the mouse
    function drawCallback(~, event)
        if ~drawing
            return;
        end

        % Get current mouse position in the axis
        mousePos = imgAx.CurrentPoint;
        x = round(mousePos(1, 1));
        y = round(mousePos(1, 2));
        
        % Convert mouse position to mask resolution
        xm = ceil(x / maskFactor);
        ym = ceil(y / maskFactor);
        
        % Apply drawing/erasing within the radius
        for xr = xm - drawRadius:xm + drawRadius
            for yr = ym - drawRadius:ym + drawRadius
                if xr > 0 && xr <= size(mask, 2) && yr > 0 && yr <= size(mask, 1)
                    if eraseMode
                        mask(yr, xr) = true; % Erase
                    else
                        mask(yr, xr) = false; % Draw
                    end
                end
            end
        end
        
        % Update the mask overlay
        updateMaskDisplay(0.5);
    end
    
    % Function to update the mask display
    function updateMaskDisplay(transparency)
        if(isempty(maskOverlay) || ~isgraphics(maskOverlay))
            maskOverlay = imshow(mask, 'InitialMagnification', 'fit', 'Parent', imgAx);
            set(maskOverlay, 'XData', [1 size(mask, 2) * maskFactor]);
            set(maskOverlay, 'YData', [1 size(mask, 1) * maskFactor]);
        else
            % maskOverlay = imshow(mask, 'InitialMagnification', 'fit', 'Parent', imgAx);
        end
        %% 
        
        
        % Add mask overlay to the axis
        set(maskOverlay, 'AlphaData', transparency); % Transparency
        set(maskOverlay, 'CData', mask);
        
        % Ensure the mask is on top
        % set(imgAx, 'Children', [setdiff(imgAx.Children, maskOverlay); maskOverlay]);
    end

    % Callback for key press
    function keyPressCallback(~, event)
        if strcmp(event.Key, 'control')
            eraseMode = true; % Enable erase mode
        end
    end

    % Callback for key release
    function keyReleaseCallback(~, event)
        if strcmp(event.Key, 'control')
            eraseMode = false; % Disable erase mode
        end
    end
end
