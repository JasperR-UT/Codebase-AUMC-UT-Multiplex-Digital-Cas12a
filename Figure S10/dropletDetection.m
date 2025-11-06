function dropletData = dropletDetection(imagesStruct)
    % Function to process annotated droplet images and detect droplets in them using a minimal GUI  
    % 
    % imagesStruct: A 1xN struct array with annotated figure data
    %   - image (path to the image file)
    %   - line1 (coordinates [x1, y1])
    %   - line2 (coordinates [x2, y2])
    %
    % dropletData: Updated struct array with droplet data and detection settings.

    % Initialize output data
    dropletData = imagesStruct; % Start with input data
    currentImageIndex = 1;

    % Load first image and settings
    currentImage = [];
    preppedImage = [];
    currentLine1 = [];
    currentLine2 = [];
    currentSettings = [];
    currentDroplets = [];

    % Create UIFigure for the GUI
    fig = uifigure('Name', 'Droplet Detection', 'Position', [100, 100, 1200, 600]);
    
    % Divide the figure into two sections: image on the left, controls on the right
    mainGrid = uigridlayout(fig, [1, 2]);
    mainGrid.ColumnWidth = {'2x', '1x'};
    
    % Create axes for the image display on the left
    imgAx = uiaxes(mainGrid);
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

    % Define slider (default) parameters
    sliders = struct();
    persistent sliderParams
    sliderParams = {
        'Downscale', [1, 5], 5;
        'Brightness', [0, 1], 0.6;
        'Contrast', [0, 1],  0.95;
        'LocalBrighten', [0, 1], 1;
        'GaussianBlur', [0, 10],  4;
        'GradientBoost', [0, 10],  0;
        'CircularMaskRadius', [0, 2000],  1300;
        'LineMaskWidth', [0, 1000], 325;
        'MinRadius', [5, 100], 55;
        'MaxRadius', [5, 100], 65;
        'EdgeThreshold', [0, 0.2], 0.09;
        'Sensitivity', [0.85, 1], 0.98
    };
    sliderCount = size(sliderParams, 1);

    % Use a grid layout inside the control panel for sliders and buttons
    controlGrid = uigridlayout(controlPanel, [sliderCount + 2, 2]);
    controlGrid.RowHeight = repmat({'fit'}, 1, sliderCount + 2); % Adjust row heights automatically
    controlGrid.ColumnWidth = {'fit', '4x'}; % Adjust row heights automatically
    controlGrid.Padding = [10, 10, 10, 10];

    % Create sliders with tick marks from defaults
    for i = 1:size(sliderParams, 1)
        name = sliderParams{i, 1};
        range = sliderParams{i, 2};
        default = sliderParams{i, 3};

        % Add the slider label to the UI
        label = uilabel(controlGrid, 'Text', name, ...
            'HorizontalAlignment', 'center', ...
            'Tag', [name '_label']); % Add a tag for later reference
        label.Layout.Column = 1;
        label.Layout.Row = i;

        % Add the slider to the UI
        sliders.(name) = uislider(controlGrid, ...
                                  'Limits', range, ...
                                  'Value', default, ...
                                  'MajorTicks', linspace(range(1), range(2), 5), ...
                                  'MinorTicks', [], ...
                                  'ValueChangedFcn', @(src, event) sliderCallback(src, name));
        sliders.(name).FontSize = 10; % Explicitly set FontSize to prevent tick vanishing
        sliders.(name).Layout.Column = 2;
        sliders.(name).Layout.Row = i;
    end

    % Add buttons for progra control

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

    % Create a label to display program feedback
    processFeedbackLabel = uilabel(controlGrid, 'Text', 'Welcome! ...', ...
            'HorizontalAlignment', 'left', ...
            'FontColor', 0.3*[1 1 1], ...
            'Tag', ['notif' '_label']); % Add a tag for later reference
    processFeedbackLabel.Layout.Row = sliderCount + 2;
    processFeedbackLabel.Layout.Column = [1 2];

    % Load ffirst image
    loadImage();

    % Function to update the feedback text    
    function processFeedback(text)
        processFeedbackLabel.Text = text;
        drawnow
    end

    % Function to load the (initial) droplet detection settings
    function syncSliders()
        % Iterate over the slider parameters
        for i = 1:size(sliderParams, 1)
            name = sliderParams{i, 1};
            slider = sliders.(name);
            
            % Set to initial value if this exist
            if isfield(currentSettings, name)                
                slider.Value = currentSettings.(name);
            end
        end
    end

    % Function to update parameter when slider changes
    function sliderCallback(slider, paramName)    
        % Update the corresponding field in the settings structure
        currentSettings.(paramName) = slider.Value;

        if(strcmp(paramName,'Downscale'))
            slider.Value = round(slider.Value);
            currentSettings.(paramName) = slider.Value;
        end

        prepImage();
    end

    % Function to ensure all sliders have a starting field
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

    % Function to load an image for droplet detection
    function loadImage()

        % Load image and lines
        currentImage = imread(imagesStruct(currentImageIndex).image);
        currentLine1 = imagesStruct(currentImageIndex).line1;
        currentLine2 = imagesStruct(currentImageIndex).line2;

        % Load detection settings if present
        if isfield(imagesStruct(currentImageIndex), 'Settings') && ~isempty(imagesStruct(currentImageIndex).Settings)
            currentSettings = imagesStruct(currentImageIndex).Settings;
        else
            currentSettings = structfun(@(slider) slider.Value, sliders, 'UniformOutput', false);
        end

        % Move settings to sliders (or sliders to settings, depending on your frame of reference)
        currentSettings = populateMissingSettings(currentSettings);

        syncSliders()

        % Set sliders to the current settings
        fieldNames = fieldnames(sliders);
        for i = 1:numel(fieldNames)
            name = fieldNames{i};
            sliders.(name).Value = currentSettings.(name);
        end

        % Display the image to detect
        imshow(currentImage, 'Parent', imgAx);
    end
    
    % Function to apply pre-processing
    function prepImage(~, ~)
        preppedImage = preprocessImage(currentImage, currentSettings, ...
                                            currentLine1, currentLine2);
        
        % Update displayed image
        cla(imgAx);
        imshow(preppedImage, 'Parent', imgAx);
    end

    % Function function for droplet detection
    function detectDroplets(~, ~)
        processFeedback('droplet detection started');

        % Get settings from sliders
        currentSettings = structfun(@(slider) slider.Value, sliders, 'UniformOutput', false);

        % Detect droplets using imfindcircles
        [centers, radii] = imfindcircles(preppedImage, ...
                                         [round(currentSettings.MinRadius./currentSettings.Downscale), round(currentSettings.MaxRadius./currentSettings.Downscale)], ...
                                         'EdgeThreshold', currentSettings.EdgeThreshold, ...
                                         'Sensitivity', currentSettings.Sensitivity, ...
                                         'ObjectPolarity', 'bright');

        currentDroplets = struct('Centers', centers.*currentSettings.Downscale, 'Radii', radii.*currentSettings.Downscale);

        % Display results
        viscircles(imgAx, centers, radii, 'EdgeColor', 'b');

        % Update feedback text
        processFeedback(strcat('droplet detection complete (', num2str(length(radii)), ' droplets detected)'));
    end

    % Function to store detected droplets and settings and move to the next image
    function applyDroplets(~, ~)
        % Save current settings and droplet data
        dropletData(currentImageIndex).Settings = currentSettings;
        dropletData(currentImageIndex).Droplets = currentDroplets;

        % Move index to the next image
        currentImageIndex = currentImageIndex + 1;

        % Finalise and save results if last image processed
        if currentImageIndex > numel(imagesStruct)
            saveFileName = "droplet Data " + datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".mat";
            disp("All images processed, data saved as " + saveFileName);
            save(saveFileName, "dropletData")
            close(fig);
            return;
        end

        % Load next image
        loadImage();
    end
    
    % Function to pre-process the image based on settings and annotated lines
    function outputImage = preprocessImage(image, settings, line1, line2)

        % Change image to grayscale and adjust contrast
        image = double(rgb2gray(image))./255; 
        
        image = imlocalbrighten(image, settings.LocalBrighten);

        % Adjust brightness and contrast (deliberately simple)   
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

        % Resize here - after this place less depth in value is no problem
        image = imresize(image, 1./settings.Downscale);

        % Circular mask
        [rows, cols] = size(image);
        [X, Y] = meshgrid(1:cols, 1:rows);
        centerX = cols / 2;
        centerY = rows / 2;
        circularMask = sqrt((X - centerX).^2 + (Y - centerY).^2) <= settings.CircularMaskRadius./settings.Downscale;
        image(~circularMask) = 0;

        % Line mask
        [X, Y] = meshgrid(1:cols, 1:rows);
        % Mean line 
        line1 = sortrows(line1, 1);
        line2 = sortrows(line2, 1);
        line = (line1 + line2)./2./settings.Downscale;
        lineMask = perp(line, X, Y) > settings.LineMaskWidth./settings.Downscale;

        image(lineMask) = 0;

        outputImage = image;
    end

    % Function to determine the distance to a projceted line - used for the line mask
    function perpLength = perp(line, X, Y)
        % Input:
        %   line - [x1 y1; x2 y2], two points defining the line
        %   X, Y - Meshgrid matrices for the grid of points
        %
        % Output:
        %   perpLength - Matrix of perpendicular projection lengths
    
        % Extract line points
        x1 = line(1, 1); y1 = line(1, 2);
        x2 = line(2, 1); y2 = line(2, 2);
    
        % Direction vector of the line
        v = [x2 - x1, y2 - y1];
    
        % Compute vector components for w
        wx = X - x1;
        wy = Y - y1;
    
        % Cross product magnitude (2D version)
        crossProduct = v(1) .* wy - v(2) .* wx;
    
        % Magnitude of the line direction vector
        vMagnitude = sqrt(v(1).^2 + v(2).^2);
    
        % Perpendicular projection lengths
        perpLength = abs(crossProduct) / vMagnitude;
    end
end
