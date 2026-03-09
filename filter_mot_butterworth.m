function filter_mot_butterworth()
% FILTER_MOT_BUTTERWORTH
%   Select a comma/tab/space-separated .mot file, preserve header, apply a
%   low-pass Butterworth filter to data columns (excluding time), and
%   rewrite a new filtered .mot file alongside the original.
%
%   Robust to:
%     - Presence/absence of 'endheader'
%     - Comma, tab, semicolon, or space delimiters
%     - Presence/absence of a column-name row
%     - Mixed line endings and encodings
%
%   Requires: Signal Processing Toolbox (butter, filtfilt).
clear
clc

    %----- Select file -----
    [fname, fpath] = uigetfile({'*.mot','MOT files (*.mot)'}, ...
                               'Select a .mot file to filter');
    if isequal(fname,0)
        disp('No file selected. Exiting.');
        return;
    end
    inFile = fullfile(fpath, fname);

    %----- Read all lines (verbatim) -----
    rawLines = readAllLines(inFile);
    if isempty(rawLines)
        error('File appears to be empty or unreadable.');
    end

    %----- Find header, column names (if any), delimiter, and first data line -----
    info = findHeaderAndColumns(rawLines);

    %----- Infer delimiter if still unknown -----
    if isempty(info.delim)
        % If we had a column header line, infer from it; else from first data line
        if ~isempty(info.colHeaderLine)
            info.delim = detectDelimiter(info.colHeaderLine);
        else
            % Use the first non-empty data line
            dataLine = getFirstNonEmpty(rawLines, info.dataStartIdx);
            if isempty(dataLine)
                error('No data lines found.');
            end
            info.delim = detectDelimiter(dataLine);
        end
        if isempty(info.delim)
            % Default to comma as per your original requirement
            info.delim = ',';
        end
    end

    %----- Build variable names -----
    if ~isempty(info.colHeaderLine)
        varNames = splitLine(info.colHeaderLine, info.delim);
    else
        % No explicit variable names; weâ€™ll infer count from first data row
        firstData = getFirstNonEmpty(rawLines, info.dataStartIdx);
        tokens = splitLine(firstData, info.delim);
        nCols = numel(tokens);
        varNames = defaultVarNames(nCols);
    end

    %----- Parse numeric data with textscan (stable across MATLAB versions) -----
    [X, nCols, nRows] = readNumericBlock(inFile, info.dataStartIdx-1, info.delim, numel(varNames));
    if nCols ~= numel(varNames)
        % If mismatch, prefer column count from data to avoid dimension errors
        warning('Column count mismatch (names=%d, data=%d). Using data column count.', numel(varNames), nCols);
        varNames = defaultVarNames(nCols);
    end
    if nRows < 3
        error('Too few data rows (%d) to filter.', nRows);
    end

        
    % --- Zero GRFs when vertical < 20 N (before filtering) ---
    % If your lab is Z-up, change 'VerticalAxis','Z'
    X = zeroGRFsBelowThreshold(varNames, X, ...
        'VerticalAxis','Y', ...     % 'Y' for OpenSim default; use 'Z' if your vertical axis is Z
        'Threshold', 20, ...
        'IncludeMoments', true, ...
        'IncludePoint', true);

    %----- Determine time column -----
    timeColIdx = find(strcmpi(varNames, 'time'), 1, 'first');
    if isempty(timeColIdx)
        % Prefer first strictly increasing numeric column
        if all(isfinite(X(:,1))) && all(diff(X(:,1)) > 0)
            timeColIdx = 1;
        else
            warning('No "time" column detected; using first column as time.');
            timeColIdx = 1;
        end
    end

    timeVec = X(:, timeColIdx);
    dt = median(diff(timeVec));
    if ~(isfinite(dt) && dt > 0)
        error('Invalid or non-positive time step detected.');
    end
    Fs  = 1/dt;
    nyq = Fs/2;

    %----- Get filter parameters from user -----
    defCutoffHz = '6';
    defOrder    = '4';
    try
        answer = inputdlg({ ...
            sprintf('Low-pass cutoff frequency (Hz) [Nyquist=%.4g Hz]:', nyq), ...
            'Butterworth order (even integer recommended):' }, ...
            'Filter parameters', [1, 55], {defCutoffHz, defOrder});
        if isempty(answer), disp('Cancelled.'); return; end
    catch
        fprintf('Nyquist frequency = %.4g Hz\n', nyq);
        answer = {input(sprintf('Low-pass cutoff (Hz) [default %s]: ', defCutoffHz), 's'), ...
                  input(sprintf('Order [default %s]: ', defOrder), 's')};
        if isempty(answer{1}), answer{1} = defCutoffHz; end
        if isempty(answer{2}), answer{2} = defOrder;    end
    end

    fc = str2double(answer{1});
    n  = round(str2double(answer{2}));
    if ~(isfinite(fc) && fc > 0), error('Invalid cutoff frequency.'); end
    if ~(isfinite(n) && n >= 1),  error('Invalid filter order.');     end
    if fc >= nyq
        newFc = 0.95*nyq;
        warning('Cutoff >= Nyquist. Using %.6g Hz instead.', newFc);
        fc = newFc;
    end

    %----- Design low-pass Butterworth and filter all but time -----
    Wn = fc / nyq;
    [b, a] = butter(n, Wn, 'low');

    Xf = X;
    for j = 1:size(X,2)
        if j == timeColIdx, continue; end
        col = X(:, j);
        if all(isfinite(col))
            Xf(:, j) = filtfilt(b, a, col);
        else
            warning('Column %d has non-finite values. Skipping filter on that column.', j);
        end
    end

    %----- Output file name -----
    [~, base, ext] = fileparts(inFile);
    outFile = fullfile(fpath, [base '_filtered' ext]);

    %----- Compose column header line if needed -----
    colHeaderLineOut = info.colHeaderLine;
    if isempty(colHeaderLineOut)
        colHeaderLineOut = strjoin(varNames, info.delim);
    end

    %----- Write the output file -----
    writeMot(outFile, info.headerLines, colHeaderLineOut, Xf, info.delim);

    fprintf('Filtered file written to:\n%s\n', outFile);
end

% ================= Helper functions =================

function lines = readAllLines(filename)
    % Robust line reader for all MATLAB versions
    try
        txt = fileread(filename);
    catch ME
        error('Cannot open or read file "%s": %s', filename, ME.message);
    end
    parts = regexp(txt, '\r\n|\n|\r', 'split');
    if ~isempty(parts) && isempty(parts{end})
        parts(end) = [];
    end
    lines = parts(:);
end

function info = findHeaderAndColumns(lines)
% Returns a struct with:
%   headerLines     : cellstr header block (may be empty)
%   colHeaderLine   : char row containing variable names (may be '')
%   dataStartIdx    : 1-based index of first data line
%   delim           : delimiter char (',', '\t', ';', ' ') or ''
%
% Strategy:
%   1) If 'endheader' exists, header = up to that line. Next non-empty line
%      is column header if it contains letters; else data starts there.
%   2) Else, find first likely numeric data line. The non-empty line just
%      before it that contains letters is treated as the column header.
%      Everything before that is header.

    info.headerLines   = {};
    info.colHeaderLine = '';
    info.dataStartIdx  = 1;
    info.delim         = '';

    n = numel(lines);
    if n == 0, return; end

    % (1) Look for explicit 'endheader'
    endHeaderIdx = find(contains(lower(lines), 'endheader'), 1, 'first');
    if ~isempty(endHeaderIdx)
        info.headerLines = lines(1:endHeaderIdx);
        idx = getFirstNonEmpty(lines, endHeaderIdx + 1);
        if isempty(idx)
            % File ends after header
            info.dataStartIdx = endHeaderIdx + 1;
            return;
        end

        % If next non-empty line has letters, consider it the column header
        if containsAlpha(lines{idx})
            info.colHeaderLine = lines{idx};
            info.delim         = detectDelimiter(info.colHeaderLine);
            info.dataStartIdx  = getFirstNonEmpty(lines, idx + 1);
            if isempty(info.dataStartIdx), info.dataStartIdx = idx + 1; end
        else
            % No explicit column names; data starts here
            info.dataStartIdx = idx;
            % infer delimiter from first data line later
        end
        return;
    end

    % (2) No 'endheader': find first numeric data line
    firstDataIdx = 0;
    for i = 1:n
        s = lines{i};
        if isempty(strtrim(s)), continue; end
        if isLikelyNumericRow(s)
            firstDataIdx = i;
            break;
        end
    end
    if firstDataIdx == 0
        % Could not find numeric data line. Treat everything as header.
        info.headerLines  = lines;
        info.dataStartIdx = n + 1;
        return;
    end

    % Check if a preceding non-empty line looks like a column header
    namesIdx = 0;
    k = firstDataIdx - 1;
    while k >= 1 && isempty(strtrim(lines{k}))
        k = k - 1;
    end
    if k >= 1 && containsAlpha(lines{k})
        namesIdx = k;
    end

    if namesIdx > 0
        info.headerLines   = lines(1:max(namesIdx-1,0));
        info.colHeaderLine = lines{namesIdx};
        info.delim         = detectDelimiter(info.colHeaderLine);
        info.dataStartIdx  = firstDataIdx;
    else
        info.headerLines   = lines(1:firstDataIdx-1);
        info.colHeaderLine = '';
        info.dataStartIdx  = firstDataIdx;
        % delimiter will be inferred from first data line later
    end
end

function idx = getFirstNonEmpty(lines, startIdx)
    idx = [];
    for k = startIdx:numel(lines)
        if ~isempty(strtrim(lines{k}))
            idx = k; return;
        end
    end
end

function tf = containsAlpha(s)
    tf = ~isempty(regexp(s, '[A-Za-z]', 'once'));
end

function tf = isLikelyNumericRow(s)
    if isempty(s)
        tf = false; return;
    end
    if ~isempty(regexp(s, '[A-Za-z]', 'once'))
        tf = false; return;
    end
    % Split on likely delimiters and check tokens are numeric
    tokens = regexp(s, '[,;\t ]+', 'split');
    tokens = tokens(~cellfun('isempty', tokens));
    if numel(tokens) < 2
        tf = false; return;
    end
    numRe = '^[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?$';
    tf = all(~cellfun('isempty', regexp(tokens, numRe, 'once')));
end

function delim = detectDelimiter(s)
    if contains(s, ',')
        delim = ',';
    elseif contains(s, sprintf('\t'))
        delim = sprintf('\t');
    elseif contains(s, ';')
        delim = ';';
    elseif contains(s, ' ')
        delim = ' ';
    else
        delim = '';
    end
end

function out = splitLine(s, delim)
    if delim == ' '
        % Collapse multiple spaces/tabs if space-delimited
        out = regexp(s, '\s+', 'split');
    else
        out = regexp(s, regexpescape(delim), 'split');
    end
    out = out(~cellfun('isempty', out));
end

function esc = regexpescape(s)
    % Escape delimiter for regexp split when needed
    meta = '{}.*+?^$|\';
    esc = '';
    for i = 1:length(s)
        if contains(meta, s(i))
            esc = [esc '\' s(i)]; %#ok<AGROW>
        else
            esc = [esc s(i)]; %#ok<AGROW>
        end
    end
end

function names = defaultVarNames(n)
    names = cell(1,n);
    names{1} = 'time';
    for k = 2:n
        names{k} = sprintf('col%d', k);
    end
end

function [X, nCols, nRows] = readNumericBlock(filename, headerLinesToSkip, delim, expectedCols)
    % Robust numeric block reader using textscan, compatible with older MATLAB versions.
    % - Omits TreatAsEmpty when not needed (avoids error with {''})
    % - Omits CommentStyle when not used
    % - Supports space-delimited data with MultipleDelimsAsOne
    % - Probes column count if expectedCols not provided

    fid = fopen(filename, 'r');
    if fid == -1, error('Cannot open file: %s', filename); end
    c = onCleanup(@() fclose(fid));

    % -------- Determine format string --------
    fmt = '';
    if nargin >= 4 && ~isempty(expectedCols) && expectedCols > 0
        fmt = repmat('%f', 1, expectedCols);
    else
        % Skip header lines to probe first data line
        for i = 1:headerLinesToSkip
            if feof(fid), break; end
            fgetl(fid);
        end
        pos = ftell(fid);
        firstData = fgetl(fid);
        if ~ischar(firstData)
            error('No data lines found after header.');
        end
        % Infer delimiter if unknown
        if isempty(delim)
            delim = detectDelimiter(firstData);
            if isempty(delim), delim = ','; end
        end
        tokens = splitLine(firstData, delimIfUnknown(firstData, delim));
        nGuess = numel(tokens);
        if nGuess < 1
            error('Could not infer number of numeric columns from first data row.');
        end
        fmt = repmat('%f', 1, nGuess);
        % Rewind to start of data
        fseek(fid, pos, 'bof');
    end

    % -------- Assemble textscan args (omit fragile options) --------
    args = {'Delimiter', delim, 'HeaderLines', headerLinesToSkip, 'CollectOutput', true};

    % If delimiter is space, collapse multiple spaces/tabs
    if strcmp(delim, ' ')
        args = [args, {'MultipleDelimsAsOne', true}];
    end

    % DO NOT set 'TreatAsEmpty' with {''} â€" older MATLAB errors on empty tokens
    % If you want to treat specific tokens as empty, uncomment and use non-empty strings, e.g.:
    % args = [args, {'TreatAsEmpty', {'NA', 'NaN'}}];

    % DO NOT pass empty CommentStyle â€" omit unless you have a real comment marker
    % Example if you have comments starting with '#':
    % args = [args, {'CommentStyle', '#'}];

    % -------- Read data --------
    C = textscan(fid, fmt, args{:});
    if isempty(C) || isempty(C{1})
        X = zeros(0,0);
        nCols = 0; nRows = 0;
        return;
    end

    X = C{1};
    nRows = size(X,1);
    nCols = size(X,2);
end

function d = delimIfUnknown(line, d)
    if isempty(d)
        d = detectDelimiter(line);
        if isempty(d), d = ','; end
    end
end

function writeMot(outFile, headerLines, colHeaderLine, X, delim)
    fid = fopen(outFile, 'w');
    if fid == -1, error('Cannot open file for writing: %s', outFile); end
    c = onCleanup(@() fclose(fid));

    % Write header exactly as-is
    for i = 1:numel(headerLines)
        fprintf(fid, '%s\n', headerLines{i});
    end

    % Write column header line
    fprintf(fid, '%s\n', colHeaderLine);

    % Write data with stable formatting
    nCols = size(X,2);
    fmtParts = repmat({'%.8f'}, 1, nCols);
    rowFmt = strjoin(fmtParts, delim);
    rowFmt = [rowFmt '\n'];

    for r = 1:size(X,1)
        fprintf(fid, rowFmt, X(r, :));
    end
end


function X = zeroGRFsBelowThreshold(varNames, X, varargin)
% ZEROGRFSBELOWTHRESHOLD Zero all GRF force components when vertical GRF < threshold.
%
% Usage:
%   X = zeroGRFsBelowThreshold(varNames, X, 'VerticalAxis','Y', ...
%                              'Threshold',20, 'IncludeMoments',true, 'IncludePoint',true)
%
% Assumes OpenSim-style naming like:
%   <prefix>ground_force_vx, <prefix>ground_force_vy, <prefix>ground_force_vz
%   <prefix>ground_moment_vx, <prefix>ground_moment_vy, <prefix>ground_moment_vz
%   <prefix>ground_force_px, <prefix>ground_force_py, <prefix>ground_force_pz  (optional)
%
% <prefix> can encode side or body (e.g., '1_', 'r_', 'left_', or empty).
%
% Parameters:
%   VerticalAxis   : 'Y' (OpenSim default) or 'Z'
%   Threshold      : scalar (Newtons), default 20
%   IncludeMoments : true/false, default true
%   IncludePoint   : true/false, default true (COP/point-of-application columns, if they exist)

    p = inputParser;
    p.addParameter('VerticalAxis','Y', @(s)ischar(s) || isstring(s));
    p.addParameter('Threshold',20, @(x)isnumeric(x) && isscalar(x) && isfinite(x) && x>=0);
    p.addParameter('IncludeMoments',true, @(x)islogical(x) || isnumeric(x));
    p.addParameter('IncludePoint',true, @(x)islogical(x) || isnumeric(x));
    p.parse(varargin{:});
    verticalAxis   = upper(char(p.Results.VerticalAxis));
    thresholdN     = p.Results.Threshold;
    includeMoments = logical(p.Results.IncludeMoments);
    includePoint   = logical(p.Results.IncludePoint);

    % Choose component tags based on vertical axis
    switch verticalAxis
        case 'Y'
            compTags = struct('fx','vx', 'fy','vy', 'fz','vz', 'px','px', 'py','py', 'pz','pz', 'vtag','vy');
        case 'Z'
            % Z-up labs sometimes store vertical as 'vz'
            compTags = struct('fx','vx', 'fy','vy', 'fz','vz', 'px','px', 'py','py', 'pz','pz', 'vtag','vz');
        otherwise
            error('VerticalAxis must be ''Y'' or ''Z''.');
    end

    % Find all force component columns that look like ground_force_v*
    nameList = string(varNames(:)');
    forceMask = contains(nameList, "vy");
    forceNames = nameList(forceMask);

    if isempty(forceNames)
        warning('No columns matching "*ground_force_v*" were found. No GRF zeroing applied.');
        return;
    end

    % Build groups by stripping the trailing '_v?' to get a group prefix
    % Example: 'right_ground_force_vy' -> prefix 'right_ground_force_'
    groupPrefixes = unique( extractBefore(forceNames, strlength(forceNames)-1) ); % removes last 2 chars 'v?'

    % For each group, locate indices for force (vx, vy/vz, vz/vy), moments, and point-of-application
    for g = 1:numel(groupPrefixes)
        pref = groupPrefixes(g);

        % Force component names for this group
        f_x = pref + compTags.fx;
        f_y = pref + compTags.fy;
        f_z = pref + compTags.fz;
        f_v = pref + compTags.vtag;  % vertical component for thresholding

        idx_fx = find(nameList == f_x, 1);
        idx_fy = find(nameList == f_y, 1);
        idx_fz = find(nameList == f_z, 1);
        idx_fv = find(nameList == f_v, 1);

        if isempty(idx_fv) || isempty(idx_fx) || isempty(idx_fy) || isempty(idx_fz)
            % Incomplete group; skip gracefully
            continue;
        end

        % Build optional moment and point-of-application indexes if requested
        idx_mx = []; idx_my = []; idx_mz = [];
        idx_px = []; idx_py = []; idx_pz = [];

        if includeMoments
            % Moments typically share the same prefix but with 'ground_moment_v?'
            momPref = replace(pref, "ground_force_", "ground_moment_");
            mx = momPref + compTags.fx;  % 'vx'
            my = momPref + compTags.fy;  % 'vy' or 'vz' depending on axis
            mz = momPref + compTags.fz;  % 'vz' or 'vy'
            idx_mx = find(nameList == mx, 1);
            idx_my = find(nameList == my, 1);
            idx_mz = find(nameList == mz, 1);
        end

        if includePoint
            % Point-of-application in OpenSim is often 'ground_force_p?'
            ptPref = replace(pref, "ground_force_", "ground_force_"); % same prefix; just p? components
            px = ptPref + 'px';
            py = ptPref + 'py';
            pz = ptPref + 'pz';
            idx_px = find(nameList == px, 1);
            idx_py = find(nameList == py, 1);
            idx_pz = find(nameList == pz, 1);
        end

        % Create the stance mask from the *unfiltered* vertical component
        vertical = X(:, idx_fv);
        maskSwing = vertical < thresholdN;

        if any(maskSwing)
            colsToZero = [idx_fx, idx_fy, idx_fz];
            if ~isempty(idx_mx), colsToZero = [colsToZero, idx_mx]; end
            if ~isempty(idx_my), colsToZero = [colsToZero, idx_my]; end
            if ~isempty(idx_mz), colsToZero = [colsToZero, idx_mz]; end
            if ~isempty(idx_px), colsToZero = [colsToZero, idx_px]; end
            if ~isempty(idx_py), colsToZero = [colsToZero, idx_py]; end
            if ~isempty(idx_pz), colsToZero = [colsToZero, idx_pz]; end

            X(maskSwing, colsToZero) = 0;
        end
    end
end
