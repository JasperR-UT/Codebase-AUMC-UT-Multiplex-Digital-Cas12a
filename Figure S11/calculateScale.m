function micronPerPx = calculateScale(distributionData, realLengthMicron)
    % Function to allow determining the scale from annotating known dimensions on a microscopy image
    %
    %   distributionData:   Data from distribution GUI containing image paths
    %   realLengthMicron:   Known dimension of structure to annotate
    %
    %   micronPerPx:        scaling factor

    % Loop over all images in set
    for i = 1:numel(distributionData)
        % Load image
        data = distributionData(i);

        img = imread(data.image);
        
        % Display the image
        imshow(img);
        title('Draw a line to set the scale');
        
        % Let the user draw a line
        h = drawline;
        position = h.Position;
        
        % Calculate the Euclidean distance (in pixels) between two points
        pixelLength = sqrt((position(2,1) - position(1,1))^2 + (position(2,2) - position(1,2))^2);
        disp(['Line length in pixels: ', num2str(pixelLength)]);
        
        % Compute scale factor (µm per pixel)
        micronPerPx = realLengthMicron / pixelLength;
        disp(['Scaling factor: ', num2str(micronPerPx), ' µm/px']);
    
    end

end