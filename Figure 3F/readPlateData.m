function [wellNames, wellData, durationData] = readPlateData(filePath)
    % Parse plate reader .txt into data matrices
    %
    % [wellNames, wellData, durationData] = readPlateData(filePath)
    %   filePath:   array with well names as strings
    %
    %   wellNames:      array with the well names of wells containing data
    %   wellData:       array with the datapoints corresponding to the names in wellNames
    %   durationData:   vector with timestamps of the datapoints

    %step one, make a matrix called well_data with all measurement points
    
    % Read the entire content of the file
    file_content = fileread(filePath);
    
    % Find the position of the start of the data
    dataStart = strfind(file_content, '00:00:00');
    dataContent = file_content(dataStart:end);
    % Split the data content into lines
    dataLines = strsplit(dataContent, '\n');
    % truncate the newlines
    dataLines = cellfun(@(x) x(1:end-1), dataLines, 'UniformOutput', false);


    % Get the line above data_start
    newline_position = max(find(file_content(1:dataStart-2) == newline, 1, 'last'));
    wellNames_line = file_content(newline_position + 1:dataStart - 2); 
    wellNames = strsplit(wellNames_line, '\t');
    wellNames = wellNames(3:end-2); % Skip the first two values and newline
    
    % Initialize time values and well data storage
    timeValues = {};
    wellData = cell(numel(dataLines), numel(wellNames));
   
    % Add 0 values to wells without data
    firstRowData = strrep(dataLines{1}, sprintf('\t\t'), sprintf('\t0\t')); % 387 chars
    firstRowData = strsplit(firstRowData, '\t');
    firstRowData = firstRowData(3:end-1);

    firstRowData = cellfun(@str2double, firstRowData); % Also converts #SAT to NaN
    
    % Filter out well names without data
    wellNames = wellNames(firstRowData(1:end) ~= 0);

    % 384 well names
    for i = 1:numel(dataLines)
        line = dataLines{i};
        if ~isempty(line)
            % Match tab-separated values using regular expression
            matches = regexp(line, '[^\t]*', 'match');
            
            % Extract and store time value
            timeValues{end+1} = matches{1};
            
            % Extract and store well data
            data_matches = matches(3:end); % Start from the third match
            data_values = cellfun(@str2double, data_matches); % Convert to numbers
            wellData(i, 1:numel(data_values)) = num2cell(data_values);
        end
    end

    % Convert time values to durations
    durationData = datetime(timeValues, 'Format', 'HH:mm:ss');    
end