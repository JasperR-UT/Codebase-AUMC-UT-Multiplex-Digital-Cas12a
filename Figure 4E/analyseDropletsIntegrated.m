% Process images of droplets in a specific integrated chambers

folderPath = "integrated";

% Get a list of all image files in the specified folder
imagePaths = dir(fullfile(folderPath, '*.png'));  % Change '*.png' to your image format (e.g., '*.jpg', '*.tif', etc.)

imagePaths = cellfun(@(s) strcat(folderPath + "/", s), {imagePaths.name});

imagePaths = imagePaths(end-1:end-1); % first and last image do not meet quality standards

% Run GUI to label channel side walls (used for masking)
imagesc(channel);
imageData = drawTwoLinesOnImages(imagePaths);

% Save labelled iamge data
saveFileName = "imageData " + datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".mat";
disp("All images processed, data saved as " + saveFileName);
save(saveFileName, "imageData")