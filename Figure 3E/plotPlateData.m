function plotPlateData(wellNames, wellData, durationData, varargin)
    % Quickly plot all wells to allow cross-checking conditions
    %
    % fitFluorescence(wellNames, wellData, durationData, setNames, concentrationData, varargin):
    %   wellNames:          cell array with well coordinates
    %   wellData:           cell array  with well fluorescence datapoints
    %   durationData:       array with times corresponding to each well datapoint
 
    % Variable arguments
    p = inputParser;
    addParameter(p, 'yMax', 0); % Give all plots same y scale - that of the largest signal

    parse(p, varargin{:});

    yMax = p.Results.yMax;

    % Convert cell array to numeric matrix
    numericWellData = cell2mat(wellData); 

    durationData = durationData(~isnat(durationData));

    % Extract alphabetic and numeric parts of the coordinates
    letters = cellfun(@(x) x(1), wellNames, 'UniformOutput', false);
    numbers = cellfun(@(x) str2double(x(2:end)), wellNames);

    % Find the minimum alphabetic and numeric values
    min_letter = min(cell2mat(letters) - 'A')  + 1;
    max_letter = max(cell2mat(letters) - 'A') + 1;
    min_number = min(numbers);
    max_number = max(numbers);

    letter_range = max_letter-min_letter+1;
    number_range = max_number-min_number+1;

    % Plot the block with wells that have data
    for i = 1:length(wellNames)
        % Assemble coordinates
        letter = letters{i} - 'A' - min_letter + 2;
        number = numbers(i) - min_number + 1;

        % Draw well data
        subplot(letter_range, number_range, (letter-1)*number_range+number)
        plot(durationData, numericWellData(:, i), 'Color', .5*[0 0 1] + .5*[0 1 .5]);
        
        % Format
        title(wellNames(i))
        set(gca, 'XTick', [], 'YTick', []);
        
        % Scale
        if(yMax > 0)
            ylim([0, yMax]);
        end
    end

end