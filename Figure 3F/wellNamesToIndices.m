function indices = wellNamesToIndices(wellNames)
    % Converts a cell array of well names (e.g., 'H10') to column indices for a 384 well-plate format (1-384)
    %
    % indices = wellNamesToIndices(wellNames)
    %   wellNames:          array with well names as strings
    %
    %   indices:            indices of the input names
    %
    
    % Row labels and columns
    rows = 'A':'P';  
    numCols = 24;

    indices = zeros(size(wellNames));
    
    % for each well, find index
    for i = 1:numel(wellNames)
        name = wellNames{i};

        % Split coordinates
        rowChar = name(1);
        colNum = str2double(name(2:end));

        % Find coordinate indices
        rowIndex = find(rows == rowChar)
        index = (rowIndex - 1) * numCols + colNum;

        indices(i) = index;
    end
end