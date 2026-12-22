function generate_docs(metrics_or_path)
% GENERATE_DOCS  Renders README.md and docs/*.md from docs/templates/*.tpl
%   by pulling ALL numerical values, parameters, and tables from the
%   MATLAB simulation output snapshot (outputs/metrics.json).
%
%   USAGE:
%     generate_docs()                    % Reads ../outputs/metrics.json
%     generate_docs('path/to/metrics.json')
%     generate_docs(M)                   % Accepts metrics struct directly
%
%   HOW IT WORKS:
%     1. Loads metrics struct M (scalars + pre-formatted Markdown tables).
%     2. Reads each UTF-8 template in docs/templates/*.tpl.
%     3. Replaces every {{KEY}} placeholder with M.(KEY).
%     4. Asserts ZERO unresolved {{...}} placeholders remain so typos fail
%        loudly instead of leaking raw tokens into documentation.
%     5. Writes UTF-8 rendered Markdown files to README.md and docs/*.md.
%
%   NOTE: Uses BASE MATLAB ONLY (no external toolboxes required).

    this_dir = fileparts(mfilename('fullpath'));
    root_dir = fileparts(this_dir);

    %% 1. Load Metrics Struct (from argument or outputs/metrics.json)
    if nargin < 1 || isempty(metrics_or_path)
        json_path = fullfile(root_dir, 'outputs', 'metrics.json');
        assert(exist(json_path, 'file') == 2, ...
            'metrics.json not found at %s. Run run_all_analyses first.', json_path);
        raw_json = read_utf8(json_path);
        M = jsondecode(raw_json);
    elseif ischar(metrics_or_path) || isstring(metrics_or_path)
        json_path = char(metrics_or_path);
        assert(exist(json_path, 'file') == 2, ...
            'Specified metrics file not found: %s', json_path);
        raw_json = read_utf8(json_path);
        M = jsondecode(raw_json);
    elseif isstruct(metrics_or_path)
        M = metrics_or_path;
    else
        error('Input must be a metrics struct, a JSON file path, or omitted.');
    end

    %% 2. Map Templates -> Output Markdown Documents
    tpl_dir = fullfile(root_dir, 'docs', 'templates');
    jobs = { ...
        fullfile(tpl_dir, 'README.md.tpl'),                        fullfile(root_dir, 'README.md'); ...
        fullfile(tpl_dir, 'report_draft.md.tpl'),                  fullfile(root_dir, 'docs', 'report_draft.md'); ...
        fullfile(tpl_dir, 'presentation_plan_2_students.md.tpl'),  fullfile(root_dir, 'docs', 'presentation_plan_2_students.md'); ...
        fullfile(tpl_dir, 'qa_and_defense_guide.md.tpl'),          fullfile(root_dir, 'docs', 'qa_and_defense_guide.md') ...
    };

    keys = fieldnames(M);

    %% 3. Render Every Template & Assert Zero Unresolved Tokens
    for i = 1:size(jobs, 1)
        tpl_path = jobs{i, 1};
        out_path = jobs{i, 2};
        assert(exist(tpl_path, 'file') == 2, 'Missing template file: %s', tpl_path);

        txt = read_utf8(tpl_path);

        % Replace every {{KEY}} token with its string representation
        for k = 1:numel(keys)
            key = keys{k};
            val = M.(key);
            if isnumeric(val) || islogical(val)
                val_str = num2str(val);
            elseif isstring(val)
                val_str = char(val);
            else
                val_str = val;
            end
            txt = strrep(txt, ['{{' key '}}'], val_str);
        end

        % Fail loudly if any {{UNKNOWN_KEY}} placeholder was left behind
        leftover = regexp(txt, '\{\{[^}]+\}\}', 'match');
        assert(isempty(leftover), ...
            'Unresolved template placeholder(s) in %s: %s', ...
            tpl_path, strjoin(unique(leftover), ', '));

        % Ensure destination directory exists and write UTF-8 safely
        out_folder = fileparts(out_path);
        if ~exist(out_folder, 'dir'), mkdir(out_folder); end
        write_utf8(out_path, txt);
        fprintf('Rendered doc: %s\n', out_path);
    end
end

%% ========================================================================
%% LOCAL UTF-8 FILE HELPERS (deterministic across all Windows locales)
%% ========================================================================
function str = read_utf8(filepath)
    fid = fopen(filepath, 'r', 'n', 'UTF-8');
    assert(fid > 0, 'Failed to open file for UTF-8 reading: %s', filepath);
    cleaner = onCleanup(@() fclose(fid));
    str = fread(fid, '*char')';
end

function write_utf8(filepath, content)
    fid = fopen(filepath, 'w', 'n', 'UTF-8');
    assert(fid > 0, 'Failed to open file for UTF-8 writing: %s', filepath);
    cleaner = onCleanup(@() fclose(fid));
    fwrite(fid, content, 'char');
end
