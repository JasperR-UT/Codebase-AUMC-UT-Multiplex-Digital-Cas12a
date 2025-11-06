function results = drawTwoLinesOnImages(imagePaths)
    % Function to draw and adjust two lines on multiple images using a small GUI
    %
    % results = drawTwoLinesOnImages(imagePaths)
    %   imagePaths: list of paths to the different images to process
    %
    %   results:    structure with image paths and annotated wall locations
    %

    % Create UIFigure for the GUI
    fig = uifigure('Name', 'line drawing guide', 'Position', [100, 100, 1200, 600]);

    % GUI layout
    mainGrid = uigridlayout(fig, [1, 2]);
    mainGrid.ColumnWidth = {'2x', '1x'}; %

    % Create axes for the image display on the left
    imgAx = uiaxes(mainGrid);
    imgAx.Layout.Row = 1;
    imgAx.Layout.Column = 1;

    % Configure image axis
    hold(imgAx, 'on');
    axis(imgAx, 'image'); 
    imgAx.XTick = [];
    imgAx.YTick = [];
    imgAx.XColor = 'none';
    imgAx.YColor = 'none';
    
    % Create a panel for sliders and buttons on the right
    controlPanel = uipanel(mainGrid, 'Title', 'Controls');
    controlPanel.Layout.Row = 1;
    controlPanel.Layout.Column = 2;

    controlGrid = uigridlayout(controlPanel, [2, 1]);
    controlGrid.RowHeight = {'1x', '4x'};
    controlGrid.ColumnWidth = {'1x'};

    % Initialise output struct
    results = struct('image', [], 'line1', [], 'line2', []);
    
    % Loop over all images to annotate the side walls
    numImages = length(imagePaths);
    for i = 1:numImages
        % Load in image
        img = imread(imagePaths{i});
        
        % Create a figure and display the image
        fig.Name = ['Adjust Lines for Image ', num2str(i)];
        imshow(img, 'Parent', imgAx);
        title(imgAx, 'Draw and Adjust Two Lines. Press "Accept" when done.');
        hold on;

        % Draw the first line
        hLine1 = imline(imgAx, []);

        % Draw the second line
        hLine2 = imline(imgAx, []);
        
        % Display "Accept" button once both lines are drawn
        acceptButton = uibutton(controlGrid, ...
            'Text', 'Accept', ...
            'ButtonPushedFcn', @acceptCallback);

        % Wait for user to press "Accept"
        uiwait(fig);

        % Get the final line positions
        line1Pos = hLine1.getPosition();
        line2Pos = hLine2.getPosition();

        % Store the results
        results(i).image = imagePaths{i};
        results(i).line1 = line1Pos;
        results(i).line2 = line2Pos;

        % Close the figure
        close(fig);
    end
    
    function acceptCallback(~, ~)
        % Callback for the "Accept" button
        uiresume(fig);
    end
end