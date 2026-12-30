function CoralCT_public
% CORALCT_PUBLIC  CoralCT 3.1.3 for the open sample collection.
% Run CoralCT_public in MATLAB. See https://github.com/tdecarlo19/CoralCT
% for the ten shared demo logins. Use only the published demo passwords.
% This edition creates a CoralCT_public subfolder in the selected folder.
% Data sent to the sample collection can be seen by other demo users.
% Use only non-sensitive material you have permission to share.
%
% CORALCT analysis tool for computerized tomography (CT) scans and X-rays
% of coral skeletal cores
%
% Use the MATLAB "Run" button to execute this script and then interact with
% the program through the user interface that opens.
%
%   Please contact Thomas DeCarlo (tdecarlo@tulane.edu) 
%   with any problems, questions, or concerns.
%
%   PLEASE CITE AS:
%   DeCarlo TM, Whelehan A, Hedger B, Perry D, Pompel M, Jasnos O, 
%   Strange A (2024) CoralCT: A platform for transparent and collaborative
%   analyses of growth parameters in coral skeletal cores. Limnology and 
%   Oceanography: Methods.
%   ============================
%
% The MIT License (MIT)
% 
% Copyright (c) 2025 Thomas M. DeCarlo
% 
% Permission is hereby granted, free of charge, to any person obtaining a copy
% of this software and associated documentation files (the "Software"), to deal
% in the Software without restriction, including without limitation the rights
% to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
% copies of the Software, and to permit persons to whom the Software is
% furnished to do so, subject to the following conditions:
% 
% The above copyright notice and this permission notice shall be included in all
% copies or substantial portions of the Software.
% 
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
% IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
% AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
% LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
% OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
% SOFTWARE.

% ============

% Keep this instance separate from other CoralCT sessions.
selpath=[]; saveCTdata=[]; coralDir=[]; gen=[]; X=[]; ha3=[]; UserFig=[]; fileOpen=[]; row=[]; col=[];
userBands=[]; coreIn=[]; hpxS=[]; layers=[]; pxS=[]; titleName=[];
coralName=[]; currentSections=[]; saveName=[]; newRotTotBands=[]; xs=[]; ys=[];
slabDraw=[]; areWeDone=[]; jump2band=[]; insertThisBand=[]; band2delete=[]; coral=[];
densityWholeCore=[]; extension=[]; densityTotal=[]; volume=[]; cracks=[]; crackLayers=[];
bottomCore=[]; topCore=[]; h2=[]; h3=[]; h3_width=[]; h3_std=[]; LDBdata=[]; totBands2=[]; thisSectionName=[];
dirRow=[]; thisCoralName=[]; band2erase=[]; subRegionName=[];
p_axial=[]; p_arc=[]; p_box=[]; b_points=[]; p_degrees=[]; t_degrees=[]; flipCore=[]; x1=[]; y1=[];
collectionYear=[]; collectionMonth=[]; moveOn=[]; dataOwner=[]; xrayPos=[];
xrayDPI=[]; smoothed_on=[]; dataOwners=[];

% hide standard figures
originalFigureVisibility=get(groot,'DefaultFigureVisible');
set(0,'DefaultFigureVisible','off');

% window size;
this_screen = get(0,'screensize');
this_screen(4) = this_screen(4)-120+12*(ispc && coralModernType()); % room for taskbar and title bar
% Fit both dimensions once, leaving room for the desktop and title bar.
figscale = min((this_screen(3)-32)/1112,(this_screen(4)-20)/800);

CoralCTversion = 3.13;
if ismac
    CoralCTformat = 'mchips'; % 'mchips' (Mac) or 'windows'
elseif ispc
    CoralCTformat = 'windows'; % 'mchips' (Mac) or 'windows'
else
    CoralCTformat = 'mchips';
end

themeColor1 = [0.30, 0.75, 0.93];
themeColor2 = [0.89, 0.95, 0.95]; %
themeColor3 = [0.0824, 0.3098, 0.3961];

% font size
if strcmp(CoralCTformat,'mchips') 
    fsize1 = 11;
    fsizeAdd = 0;
elseif strcmp(CoralCTformat,'windows')
    fsize1 = 9;
    fsizeAdd = 2;
end
fsize1 = fsize1*figscale;

% allows some tools to correct previous coralCT band maps to this new
% version. Set to 1 to enable. Generally, this should not be used; it is
% only for the few users of the original coralCT MATLAB scripts.
previous_bands_fixing_mode = 0;

% initialize some defaults
flipCore = 0; % flip core toggle
n_loading_vids = 5; % loading videos of coring
n_loading_vidsCT = 2; % loading videos of cores
ct = 1; % CT or X-ray toggle
smoothed_on = 0; % bands smoothed or "as-clicked" toggle
HU2dens = []; % density calibration equation, in form of HU = m*density + b
crackTol = 1; % pixels in "gap" to define cracks in core. See L&O Methods publication
thresh = []; % initialize, this is for defining skeleton vs surrounding air space
coastlon = [];
coastlat = [];
breaksBands = [];
viewText = [];

admin = ''; % No administrator sign-in in the sample edition.

% initialize figure, set visibility Off until finished setting up
if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
    UserFig = uifigure('Units','pixels','Position',...
        [(this_screen(3)-1112*figscale)/2,(this_screen(4)-800*figscale)/2,...
        1112*figscale,800*figscale],'Color',themeColor2,'Visible','off');
    set(UserFig,'Units','normalized')
else
    UserFig = figure('Visible','off','Position',figscale*[400,400,600,200],'units','normalized','Color',themeColor2);
end
UserFig.HandleVisibility = 'callback';
    UserFig.CloseRequestFcn=@coralCloseRequest;
coralFigureFonts(UserFig)
iptPointerManager(UserFig, 'enable');

% Read application assets beside the entry point, independent of pwd.
resourceRoot=fileparts(mfilename('fullpath'));
refPath = [fullfile(prefdir,'CoralCT_public') filesep];
if ~isfolder(refPath)
    [okFolder,reason] = mkdir(refPath);
    assert(okFolder,'CoralCT:PublicFolder','Cannot create the sample cache. %s',reason)
end
UserFig.Name = 'CoralCT 3.1.3 | Public sample collection';
mapsEnabled = ~batchStartupOptionUsed() && ~isempty(which('worldmap'));
sampleMapRequests = false;
sampleScores = false;

% Public sample connection from the CoralCT_public.m repository.
% The only remote roots used by this edition are coralct/CoralCache
% and coralct/hd1 under this shared sample account.
ftp_ip1 = 'sftp.hidrive.ionos.com';
ftp_ip2 = 'sftp.hidrive.ionos.com';
ftp_user1 = 'a2222258';
ftp_user2 = 'a2222258';
ftp_password = 'We<3Corals';
% Construct login without a network operation or a modal startup window.
selpath = '';
coralDir = [];
cache1 = [];
saveFileName = '';
loginSuccess = 0;
loginBusy = false;
showingLeaders = false;
leaderItems = {};
dispVidCT = [];

    function [folder,remember] = lastWorkingFolder()
        folder = '';
        remember = true;
        try
            if ispref('CoralCT_public','WorkingFolder')
                candidate = getpref('CoralCT_public','WorkingFolder');
                remember = ~isempty(candidate);
                if ischar(candidate) && isrow(candidate) && isfolder(candidate)
                    [~,leaf,ext] = fileparts(candidate);
                    if strcmp([leaf ext],'CoralCT_public'), folder = candidate; end
                end
            end
        catch
            folder = '';
        end
    end

    function rememberFolderChanged(~,~)
        choice = '';
        if rememberFolderIn.Value
            if isempty(selpath), return, end
            choice = selpath;
        end
        try
            setpref('CoralCT_public','WorkingFolder',choice);
        catch
            uialert(UserFig,'Could not save the folder setting. This session can still use the selected folder.', ...
                'Working folder','Icon','warning');
        end
    end

    function ok = writableFolder(folder)
        ok = false;
        if isempty(folder) || ~isfolder(folder), return, end
        try
            probe = tempname(folder);
            probeID = fopen(probe,'w');
            if probeID < 0, return, end
            fclose(probeID);
            delete(probe);
            ok = ~isfile(probe);
        catch
        end
    end

    function updateFolderDisplay()
        if isempty(selpath)
            set(folderPathText,'String','Choose where to store scans, band maps and other CoralCT files.', ...
                'TooltipString','');
            set(changeFolderIn,'String','Choose folder...');
        else
            displayPath = selpath;
            if numel(displayPath) > 75
                displayPath = [displayPath(1:19) '...' displayPath(end-50:end)];
            end
            set(folderPathText,'String',displayPath,'TooltipString',selpath);
            set(changeFolderIn,'String','Change folder...');
        end
    end

    function ok = selectWorkingFolder()
        ok = false;
        initial = selpath;
        if isempty(initial) || ~isfolder(initial), initial = pwd; end
        candidate = uigetdir(initial,'Choose a folder for the public sample collection');
        if isequal(candidate,0) || ~isgraphics(UserFig), return, end
        [~,leaf,ext] = fileparts(candidate);
        if ~strcmp([leaf ext],'CoralCT_public')
            candidate = fullfile(candidate,'CoralCT_public');
        end
        if (~isfolder(candidate) && ~mkdir(candidate)) || ~writableFolder(candidate)
            uialert(UserFig,'Choose a folder where CoralCT can write files.','Working folder');
            return
        end
        selpath = candidate;
        updateFolderDisplay();
        rememberFolderChanged([],[]);
        ok = true;
    end

    function changeWorkingFolder(~,~)
        if loginBusy || loginSuccess || strcmp(loginIn.Visible,'off'), return, end
        selectWorkingFolder();
    end

    function ok = requireFolder()
        ok = writableFolder(selpath) || selectWorkingFolder();
    end
    function ok = loginConnection()
        ok = ~isempty(cache1);
        if ok, return, end
        try
            cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
            cd(cache1,'coralct/CoralCache');
            ok = true;
        catch
            forgetLoginConnection();
            if isgraphics(UserFig)
                uialert(UserFig,'Cannot connect to CoralCache. Check your connection and try again.','CoralCache');
            end
            return
        end
    end

    function forgetLoginConnection()
        if ~isempty(cache1)
            try close(cache1); catch, end
        end
        cache1 = [];
    end

    function stage = newLoginStage(root)
        stage = tempname(root);
        [made,~,kind] = mkdir(stage);
        if ~made || ~isempty(kind)
            error('CoralCT:LoginStage','Cannot create a temporary folder.')
        end
    end

    function removeLoginStage(stage)
        try
            if isfolder(stage), rmdir(stage,'s'); end
        catch
        end
    end

    function result = fetchLoginCatalog(stage)
        % Always download into a new empty folder. A cached catalog must
        % never authorize a login if the transfer fails or is incomplete.
        downloaded = fullfile(stage,'coral_directory_master.txt');
        try
            mget(cache1,'coral_directory_master.txt',stage);
        catch
            error('CoralCT:DirectoryTransfer','Could not download the directory.')
        end
        if ~isfile(downloaded)
            error('CoralCT:DirectoryTransfer','The directory was not received.')
        end
        result = coralCatalogRead(downloaded);
        if ~isstruct(result) || ~isfield(result,'textdata') || ~isfield(result,'data') || ...
                ~iscell(result.textdata) || size(result.textdata,2) < 6 || ...
                ~isnumeric(result.data) || isempty(result.data) || size(result.data,2) < 9 || ...
                size(result.textdata,1) ~= size(result.data,1)+1
            error('CoralCT:InvalidDirectory','Incomplete CoralCache directory.')
        end
    end

    function installLoginCatalog()
        destination = fullfile(selpath,'my_corals');
        try
            if ~isfolder(destination), mkdir(destination); end
            stage = newLoginStage(destination);
        catch
            error('CoralCT:DirectoryWrite','Cannot prepare the working folder.')
        end
        freeStage = onCleanup(@()removeLoginStage(stage)); %#ok<NASGU>
        fresh = fetchLoginCatalog(stage);
        newRegions = unique(fresh.textdata(2:end,3));
        filename = 'coral_directory_master.txt';
        target = fullfile(destination,filename);
        try
            saved = ~isfolder(target) && movefile(fullfile(stage,filename),target,'f');
        catch
            saved = false;
        end
        if ~saved
            error('CoralCT:DirectoryWrite','Cannot save the CoralCache directory.')
        end
        % Preserve an optional leading prompt in the display only.
        displayed = regionIn.String;
        if ischar(displayed), displayed = cellstr(displayed); end
        prefix = displayed(1:max(0,numel(displayed)-numel(regionList)));
        set(regionIn,'Value',1,'String',[prefix(:);newRegions(:)]);
        regionList = newRegions;
        coralDir = fresh;
    end
% Only the public README accounts can sign in. The names and passwords
% below the title are ordinary edit controls for these shared accounts.
regionList = {'Waiting for login...'}; % Populated from a fresh catalog after authentication.
pWorldMap = [];
if coralModernType()
    htextUser = coralUi(@uilabel,figscale,13,UserFig,'Text','Username:',...
        'Position',figscale*[320 745 120 25],'BackgroundColor',themeColor1,'FontColor',[0 0 0],...
        'HorizontalAlignment','center','VerticalAlignment','center');
else
    htextUser = coralUi(@uicontrol,figscale,[13 320 745 120 25],UserFig,'Style','text','String','Username:',...
    'Position',figscale*[320,750,150,20],'Units','normalized','BackgroundColor',themeColor1,'ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial');
end

% Create edit bar for user to type username
UserSetIn = coralUi(@uicontrol,figscale,[13 445 745 130 25],UserFig,'Style','Edit',...
    'Position',figscale*[475,750,100,20],'Units','normalized','String','TestUser1');
if coralModernType()
    htextPassword = coralUi(@uilabel,figscale,13,UserFig,'Text','Password:',...
        'Position',figscale*[320 710 120 25],'BackgroundColor',themeColor1,'FontColor',[0 0 0],...
        'HorizontalAlignment','center','VerticalAlignment','center');
else
    htextPassword = coralUi(@uicontrol,figscale,[13 320 710 120 25],UserFig,'Style','text','String','Password:',...
    'Position',figscale*[320,710,150,20],'Units','normalized','BackgroundColor',themeColor1,'ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial');
end
passwordIn = coralUi(@uicontrol,figscale,[13 445 710 130 25],UserFig,'Style','Edit',...
    'Position',figscale*[475,710,100,20],'Units','normalized','String','TestPassword1');
loginIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String','Login','Visible','on',...
    'Position',figscale*[600,710,160,60],'Units','normalized','FontSize',fsize1,'FontName','Arial','BackgroundColor',[0.46, 0.82, 0.93],'Callback',@login);

noSuchUser = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','BackgroundColor',themeColor2,'String','Use a sample username from TestUser1 to TestUser10.',...
    'Position',figscale*[226,595,660,30],'Units','normalized','FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Visible','off');

wrongPassword = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','BackgroundColor',themeColor2,'String','Incorrect sample password. Check the list on GitHub.',...
    'Position',figscale*[226,595,660,30],'Units','normalized','FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Visible','off');

sampleNote = coralUi(@uicontrol,figscale,15,UserFig,'Style','text','BackgroundColor',themeColor2, ...
    'String',{'Public sample collection  |  TestUser1 through TestUser10'; ...
    'These accounts are shared. Use only the demo passwords listed on GitHub.'}, ...
    'Position',figscale*[80,638,952,58],'Units','normalized','FontName','Arial','FontSize',fsize1);
sampleHelp = coralUi(@uihyperlink,figscale,14,UserFig,'URL','https://github.com/tdecarlo19/CoralCT#readme', ...
    'Text','Sample logins on GitHub','Position',figscale*[185,10,255,36]);
getUserGuideIn = coralUi(@uihyperlink,figscale,14,UserFig, ...
    'URL','https://www.reeflab.science/uploads/1/3/0/8/130817513/coralct-userguide-3-1-3.pdf', ...
    'Text','CoralCT user guide','Position',figscale*[472,10,200,36]);
contactLink = coralUi(@uihyperlink,figscale,14,UserFig,'URL','mailto:tdecarlo@tulane.edu', ...
    'Text','Email us at tdecarlo@tulane.edu','Position',figscale*[715,10,348,36]);
loginItems = {loginIn,UserSetIn,passwordIn,htextUser,htextPassword,sampleNote, ...
    sampleHelp,getUserGuideIn,contactLink,noSuchUser,wrongPassword};
    function setLoginBusy(message)
        loginBusy = true;
        set(startupStatus,'String',message,'Visible','on');
        set(noSuchUser,'Visible','off');
        set(wrongPassword,'Visible','off');
        toggleLoginInputs('off');
        drawnow nocallbacks
    end

    function toggleLoginInputs(state)
        items = {loginIn,changeFolderIn,rememberFolderIn,leaderboardIn,UserSetIn,passwordIn};
        for kInput = 1:numel(items)
            if isgraphics(items{kInput}), set(items{kInput},'Enable',state); end
        end
    end

    function releaseLoginBusy()
        loginBusy = false;
        if ~isgraphics(UserFig), return, end
        set(startupStatus,'Visible','off');
        if ~loginSuccess, toggleLoginInputs('on'); end
    end

    function runLoginAction(message,action)
        % The mutable state belongs to the parent workspace. Release the
        % controls explicitly, including after an early callback return.
        try
            setLoginBusy(message);
            action();
        catch failure
            releaseLoginBusy();
            rethrow(failure)
        end
        releaseLoginBusy();
    end

    function login(~,~)
        if loginBusy || loginSuccess, return, end
        set(noSuchUser,'Visible','off');
        set(wrongPassword,'Visible','off');
        accountName = UserSetIn.String;
        if ~coralDemoName(accountName)
            set(noSuchUser,'Visible','on');
            return
        end
        if ~requireFolder(), return, end
        runLoginAction('Connecting to the CoralCT sample collection...',@()attemptLogin(accountName));
    end

    function attemptLogin(accountName)
        if ~loginConnection(), return, end
        verifyingAccount = true;
        try
            loginStage = newLoginStage(tempdir);
            releaseStage = onCleanup(@()removeLoginStage(loginStage));
            demoUsers = coralDemoRoster(cache1,loginStage);
            clear releaseStage
            if ~coralDemoMatch(demoUsers,accountName,passwordIn.String)
                set(wrongPassword,'Visible','on');
                return
            end
            clear demoUsers
            % Only advertise optional services installed on this sample server.
            try
                services = dir(cache1);
                sampleMapRequests = any(strcmp({services.name},'submitted_maps') & [services.isdir]);
                sampleScores = any(strcmp({services.name},'user_agreement_scores.csv'));
            catch
                % Read-only servers may not allow listing the catalog folder.
            end
            verifyingAccount = false;
            set(startupStatus,'String','Loading the current core directory...');
            drawnow nocallbacks
            installLoginCatalog();
        catch loginFailure
            forgetLoginConnection();
            if isgraphics(UserFig)
                if verifyingAccount
                    problemText = 'Could not complete account verification. Check the connection and working folder, then retry.';
                else
                    switch loginFailure.identifier
                        case 'CoralCT:DirectoryTransfer'
                            problemText = 'Could not download the current core directory. Check the connection and try again.';
                        case {'CoralCT:DirectoryRead','CoralCT:DirectoryWrite'}
                            problemText = 'Could not read or save the core directory. Choose a writable working folder and try again.';
                        case {'CoralCT:Directory','CoralCT:InvalidDirectory'}
                            problemText = 'The downloaded core directory is incomplete or has an unexpected format. Retry, then contact the CoralCache administrator if this continues.';
                        otherwise
                            problemText = 'Account verified, but CoralCT could not open the current core directory. Restart CoralCT and try again.';
                    end
                end
                uialert(UserFig,problemText,'CoralCache');
            end
            return
        end
        passwordIn.String = '';
        saveFileName = accountName;
        loginSuccess = 1;
        if rememberFolderIn.Value, rememberFolderChanged([],[]); end
        set(h_map_cover,'Visible','off')
        for item = 1:numel(loginItems)
            set(loginItems{item},'Visible','off')
        end
        setLoginExtras('off');
        mainMenu
        showSampleWorld();
        drawnow nocallbacks
    end

if length(num2str(CoralCTversion)) == 3
    versionText = sprintf('Version %s is now available',num2str(round(CoralCTversion*10)/10));
elseif length(num2str(CoralCTversion)) == 4
    versionText = strcat(num2str(floor(CoralCTversion*10)/10),'.',num2str(round((CoralCTversion-floor(CoralCTversion*10)/10)*100)));
end

%Coral CT text on figure
htextCoralCT = coralUi(@uicontrol,figscale,[13 10 18 140 21],UserFig,'Style','text','String',sprintf('CoralCT v%s',versionText),...
    'Position',figscale*[1,10,150,25],'Units','normalized','BackgroundColor','none','ForegroundColor',themeColor1,'FontSize',fsize1-2+fsizeAdd,'FontName','Fanta');


% Print text on figure to toggle saving the scan or not
htextSave = coralUi(@uicontrol,figscale,[13 65 730 240 25],UserFig,'Style','text','BackgroundColor',themeColor2,'String','Save image data on your drive?','Visible','off',...
    'Position',figscale*[85,720,200,25],'Units','normalized','FontSize',fsize1-4,'FontName','Arial');

% Create dropdown menu for user to choose to save the scan locally or not.
% This just means that, if yes, there is a folder saved locally that is
% titled with the core name. If no, the folder is just titled "dicoms" and
% it will be deleted the next time the CoralCT program is started.
saveDataIn = coralUi(@uicontrol,figscale,[14 85 700 200 28],UserFig,'Style','popupmenu',...
    'Position',figscale*[85,700,200,25],'Units','normalized',...
    'String',{'No','Yes'},'Visible','off',...
    'Callback',@choose2save);

% Function to store the user input choice for saving scan data
saveCTdata = 0; % initialize (and set as default to not save)
    function choose2save(src,event)
        if saveDataIn.Value == 2 % second option, which is 'yes'
            saveCTdata = 1;
        else
            saveCTdata = 0;
        end
        if ~isempty(selectedScan) && dataMode==0 && validScanSelection()
            fileOpen=coralScanFolder(selpath,coralName,sectionName,ct,saveCTdata,0);
        end
    end

% initialize some variables to store core selections:
currentSubRegions = ' ';
currentRegion = [];
subRegionIn = [];
currentSubRegion = [];
sectionIn = [];
currentCores = ' ';

% Public working folder and optional leaderboard
[selpath, rememberChoice] = lastWorkingFolder();
folderTitle = coralUi(@uicontrol,figscale,[19 220 451 672 38],UserFig,'Style','text','String','Working folder', ...
    'Position',figscale*[220,460,672,42],'Units','normalized','BackgroundColor',themeColor2, ...
    'FontSize',fsize1+4,'FontName','Arial');
folderPathText = coralUi(@uicontrol,figscale,[15 70 410 972 30],UserFig,'Style','text','String','', ...
    'Position',figscale*[70,413,972,35],'Units','normalized','BackgroundColor',themeColor2, ...
    'FontSize',fsize1,'FontName','Arial');
changeFolderIn = coralUi(@uicontrol,figscale,[16 320 353 205 42],UserFig,'Style','pushbutton','String','Choose folder...', ...
    'Position',figscale*[320,353,205,43],'Units','normalized','FontSize',fsize1,'FontName','Arial', ...
    'BackgroundColor',[0.46,0.82,0.93],'Callback',@changeWorkingFolder);
rememberFolderIn = coralUi(@uicheckbox,figscale,[14 555 358 265 32],UserFig,'Text','Remember this folder','Value',rememberChoice, ...
    'Position',figscale*[555,360,265,28],'FontSize',fsize1,'FontName','Arial', ...
    'ValueChangedFcn',@rememberFolderChanged);
folderHint = coralUi(@uicontrol,figscale,[13 106 276 900 50],UserFig,'Style','text','String', ...
    {'Sample data are stored in a CoralCT_public subfolder of the folder you choose.'; ...
    'Other users can see files sent to the sample server. Only share public data.'}, ...
    'Position',figscale*[106,255,900,64],'Units','normalized','BackgroundColor',themeColor2, ...
    'FontSize',fsize1-1,'FontName','Arial');
folderItems = {folderTitle,folderPathText,changeFolderIn,rememberFolderIn,folderHint};
leaderboardIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton','String','Show leaderboards', ...
    'Position',figscale*[425,54,262,38],'Units','normalized','FontSize',fsize1,'FontName','Arial', ...
    'Callback',@toggleLeaderboards);
startupStatus = coralUi(@uicontrol,figscale,14,UserFig,'Style','text','String','','Visible','off', ...
    'Position',figscale*[190,550,732,36],'Units','normalized','BackgroundColor',themeColor2, ...
    'FontSize',fsize1,'FontName','Arial');
updateFolderDisplay();


    function setLoginExtras(state)
        set(leaderboardIn,'Visible',state);
        folderState = 'off';
        leaderState = 'off';
        if showingLeaders, leaderState = state; else, folderState = state; end
        for kFolder = 1:numel(folderItems)
            set(folderItems{kFolder},'Visible',folderState);
        end
        for kLeader = 1:numel(leaderItems)
            set(leaderItems{kLeader},'Visible',leaderState);
        end
    end

    function toggleLeaderboards(~,~)
        if loginBusy || loginSuccess || strcmp(loginIn.Visible,'off'), return, end
        if showingLeaders
            showingLeaders = false;
            set(leaderboardIn,'String','Show leaderboards');
        else
            if isempty(leaderItems)
                try
                    runLoginAction('Loading leaderboards...',@fetchLeaderboards);
                    if isempty(leaderItems), return, end
                catch
                    forgetLoginConnection();
                    if isgraphics(UserFig)
                        uialert(UserFig,'Could not load the leaderboards. You can still try logging in.', ...
                            'CoralCache','Icon','warning');
                    end
                    return
                end
            end
            showingLeaders = true;
            set(leaderboardIn,'String','Back to working folder');
        end
        setLoginExtras('on');
    end
    function fetchLeaderboards()
        if ~loginConnection(), return, end
        leaderRoot = newLoginStage(tempdir);
        freeLeaderboard = onCleanup(@()removeLoginStage(leaderRoot)); %#ok<NASGU>
        mget(cache1,'leaderboard_names.xlsx',leaderRoot);
        countOnly = fetchLoginCatalog(leaderRoot);
        htextLeaders = [];
        htextLeadersYTD = [];
        htextTotalCores = [];
        leaderBoard = [];
        leaderBoard_2 = [];
        try
            % Leaderboard
            htextLeaders = coralUi(@uicontrol,figscale,17,UserFig,'Style','text','String','Overall Leaderboard','Visible','off',...
                'Position',figscale*[50,490,536,30],'Units','normalized','BackgroundColor','none',...
                'ForegroundColor',themeColor1,'FontSize',fsize1+2,'FontName','Arial');

            htextLeadersYTD = coralUi(@uicontrol,figscale,17,UserFig,'Style','text','String',strcat(char(datetime('today'),'yyyy'),' Leaderboard'),'Visible','off',...
                'Position',figscale*[616,490,446,30],'Units','normalized','BackgroundColor','none',...
                'ForegroundColor',themeColor1,'FontSize',fsize1+2,'FontName','Arial');

            htextTotalCores = coralUi(@uicontrol,figscale,15,UserFig,'Style','text','String',...
                sprintf('Total cores in CoralCache: %s',num2str(length(unique(countOnly.textdata(2:end,1))))),...
                'Visible','off',...
                'Position',figscale*[255,155,602,30],'Units','normalized','BackgroundColor','none',...
                'ForegroundColor',themeColor1,'FontSize',fsize1,'FontName','Arial');

            cmap_leader =       [0.8575    0.9443    0.7258
                0.7165    0.8965    0.6706
                0.5711    0.8479    0.6422
                0.4443    0.7922    0.6399
                0.3642    0.7277    0.6430
                0.3214    0.6597    0.6383
                0.2947    0.5918    0.6264
                0.2722    0.5253    0.6113
                0.2528    0.4593    0.5967
                0.2421    0.3916    0.5830];


            % Read the same workbook used by Process. Keep all participants,
            % including those with no bands yet this year. The first column
            % identifies an account and is never displayed on this screen.
            leaderRaw = readcell(fullfile(leaderRoot,'leaderboard_names.xlsx'));
            if size(leaderRaw,2)<5
                error('CoralCT:InvalidLeaderboard','Missing leaderboard columns.')
            end
            leaderRaw = leaderRaw(2:end,:);
            if size(leaderRaw,2)<6, leaderRaw(:,6) = {0}; end
            leaderCount = 0;
            leaderNames = strings(size(leaderRaw,1),1);
            leaderScores = zeros(size(leaderRaw,1),3);
            for leaderRow = 1:size(leaderRaw,1)
                leaderID = leaderRaw{leaderRow,1};
                if isempty(leaderID) || all(ismissing(leaderID),'all') || ...
                        strlength(strtrim(string(leaderID)))==0
                    continue
                end
                leaderCount = leaderCount+1;
                nameParts = strings(1,2);
                for partIndex = 1:2
                    namePart = leaderRaw{leaderRow,partIndex+1};
                    if ~isempty(namePart) && ~all(ismissing(namePart),'all')
                        nameParts(partIndex) = strtrim(string(namePart));
                    end
                end
                leaderNames(leaderCount) = strtrim(join(nameParts," "));
                if strlength(leaderNames(leaderCount))==0
                    leaderNames(leaderCount) = "Unnamed participant";
                end
                for metricIndex = 1:3
                    scoreCell = leaderRaw{leaderRow,metricIndex+3};
                    if isempty(scoreCell) || all(ismissing(scoreCell),'all'), continue, end
                    if isnumeric(scoreCell), scoreValue = double(scoreCell);
                    else, scoreValue = str2double(scoreCell);
                    end
                    if ~isscalar(scoreValue) || ~isfinite(scoreValue)
                        error('CoralCT:InvalidLeaderboard','Invalid leaderboard count.')
                    end
                    leaderScores(leaderCount,metricIndex) = scoreValue;
                end
            end
            leaderNames = leaderNames(1:leaderCount,1);
            leaderScores = leaderScores(1:leaderCount,:);
            % Preserve the current descending order by bands, then total
            % cores. Exact ties keep workbook order. Numbers are positions.
            [~,overallOrder] = sortrows(leaderScores,[-2 -1]);
            [~,yearOrder] = sortrows(leaderScores,[-3 -1]);
            rankLabels = [string((1:leaderCount).'); ""];
            leaderTotals = sum(leaderScores,1);
            overallTable = table(rankLabels,[leaderNames(overallOrder); "Totals"], ...
                [leaderScores(overallOrder,1); leaderTotals(1)], ...
                [leaderScores(overallOrder,2); leaderTotals(2)], ...
                'VariableNames',{'Rank','Observer','Cores','Bands'});
            yearTable = table(rankLabels,[leaderNames(yearOrder); "Totals"], ...
                [leaderScores(yearOrder,3); leaderTotals(3)], ...
                'VariableNames',{'Rank','Observer','Bands year-to-date'});

            % Fixed-height tables scroll vertically. Separate rank and name
            % columns allow participants to have identical display names.
            leaderBoard = uitable(UserFig,'Data',overallTable,'RowName',[], ...
                'Position',figscale*[50 205 536 285],'Visible','off','Units','normalized', ...
                'ColumnWidth',{round(58*figscale),'auto',round(80*figscale),round(90*figscale)}, ...
                'FontSize',max(9,round(12*figscale)));
            leaderBoard_2 = uitable(UserFig,'Data',yearTable,'RowName',[], ...
                'Position',figscale*[616 205 446 285],'Visible','off','Units','normalized', ...
                'ColumnWidth',{round(58*figscale),'auto',round(155*figscale)}, ...
                'FontSize',max(9,round(12*figscale)));
            leaderCenter = uistyle('HorizontalAlignment','center','FontWeight','bold');
            leaderLeft = uistyle('HorizontalAlignment','left');
            leaderBlue = uistyle('BackgroundColor',cmap_leader(10,:),'FontColor',[1 1 1]);
            leaderTotalStyle = uistyle('BackgroundColor',[0.9928 0.9944 0.8001],'FontColor',[0 0 0]);
            for leaderHandle = [leaderBoard leaderBoard_2]
                addStyle(leaderHandle,leaderCenter,'table','')
                addStyle(leaderHandle,leaderLeft,'column',2)
            end
            % Use one base style for all later rows, regardless of list
            % length. Among the top ten, cores keep their own color order.
            addStyle(leaderBoard,leaderBlue,'column',[3 4])
            addStyle(leaderBoard_2,leaderBlue,'column',3)
            topRows = min(10,leaderCount);
            [~,coreOrder] = sort(leaderScores(overallOrder(1:topRows),1),'descend');
            for leaderRank = 1:topRows
                leaderInk = [0 0 0];
                if leaderRank>=9, leaderInk = [1 1 1]; end
                leaderTone = uistyle('BackgroundColor',cmap_leader(leaderRank,:),'FontColor',leaderInk);
                addStyle(leaderBoard,leaderTone,'cell',[leaderRank,4; coreOrder(leaderRank),3])
                addStyle(leaderBoard_2,leaderTone,'cell',[leaderRank,3])
            end
            addStyle(leaderBoard,leaderTotalStyle,'row',leaderCount+1)
            addStyle(leaderBoard_2,leaderTotalStyle,'row',leaderCount+1)
            leaderItems = {htextLeaders,htextLeadersYTD,htextTotalCores,leaderBoard,leaderBoard_2};
        catch leaderError
            partial = {htextLeaders,htextLeadersYTD,htextTotalCores,leaderBoard,leaderBoard_2};
            for kPartial = 1:numel(partial)
                if ~isempty(partial{kPartial}) && isgraphics(partial{kPartial})
                    delete(partial{kPartial});
                end
            end
            rethrow(leaderError)
        end
    end

% Button for data submission:
SubmitDataIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Submit or';'edit data'},'Visible','off',...
    'Position',figscale*[680,730,160,60],'Units','normalized','BackgroundColor',[245, 100, 41]./255,'FontSize',fsize1,'FontName','Arial','Callback',@submitData);

set(UserFig,'Visible','off')

% Button for returning to main menu from data access mode:
mainMenuIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Return to main menu'},'Visible','off',...
    'Position',figscale*[680,730,320,60],'Units','normalized','BackgroundColor',[0.51, 0.77, 0.59],...
    'FontSize',fsize1,'FontName','Arial','Callback',@mainMenu);

% Function for returning to main menu
    function mainMenu(src,event)

        try set(h_map_cover,'Visible','off','Color',themeColor2,...
                'xcolor',themeColor2,'ycolor',themeColor2)
        catch
        end

        try
            delete(calibPlot)
            delete(calibLine)
            delete(calibText)
        catch
        end

        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            try delete(dispVidCT)
                set(lblGracious,'Visible','off')
            catch
            end
        end

        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            try set(userTable1,'Visible','off')
                set(userTable2,'Visible','off')
            catch
            end
        end

        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            try set(userTable3,'Visible','off')
            catch
            end
        end

        set(UserFig,'Color',themeColor2)
        
        doingManualDensCalib = 0;
        dataMode = 0;
        view_only = 0;
        resetViewSelection(0)
        flipCore = 0;

        set(mainMenuIn, 'Visible','off')
        set(openChooseIn, 'Visible','on')
        set(openLastIn,'Visible','off')
        dispName=coralSavedCaption(fullfile(selpath,'my_corals','current_scan'));
        if ~strcmp(dispName,'none')
            set(openLastIn, 'Visible','on')
            set(openLastIn, 'String',{'Open last scan';strcat('(',dispName,')')})
            coralLastScanCaption(openLastIn,dispName,figscale)
        end
        set(getDataIn, 'Visible','on')
        set(saveDataIn, 'Visible','on')
        set(htextUser, 'Visible','off')
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            set(userProfileIn,'Visible','on')
            set(coreDirIn,'Visible','on')
        end
        set(UserSetIn, 'Visible','off')
        set(htextSave, 'Visible','on')
        set(dataModeLabel, 'Visible','off')
        set(view3DBandsIn,'Visible','off')
        set(downloadDataIn,'Visible','off')
        set(previewIn,'Visible','off')
        set(fileSizePreview,'Visible','off')
        set(coreIn,'Visible','off')
        try set(subRegionIn,'Visible','off')
        catch
        end
        try set(sectionIn,'Visible','off')
        catch
        end
        set(htextCore,'Visible','off')
        set(htextSection,'Visible','off')
        set(htextsubRegion,'Visible','off')
        set(bandsMapsIn,'Visible','off')
        set(htextBands,'Visible','off')
        set(previewIn,'Visible','off')
        set(startIn,'Visible','off')
        set(htextLocked,'Visible','off')
        set(htextNoBands,'Visible','off')
        set(htextBandsLocked,'Visible','off')
        set(regionIn,'Visible','on')
        set(htextRegion,'Visible','on')
        set(SubmitDataIn,'Visible','on')
        set(calibCurveIn,'Visible','on') % ADD BACK IN FOR CALIB BUTTON
        set(htextLink4,'Visible','on')
        set(lblThanksCT,'Visible','off')
        set(lblGotMeta,'Visible','off')
        set(lblThanksMeta,'Visible','off')
        set(lblOverwrite,'Visible','off')
        set(lblUploadError,'Visible','off')
        set(lblUploadError2,'Visible','off')
        set(sendDataIn,'Visible','off')
        set(editDataIn,'Visible','off')
        set(sendDataFileIn,'Visible','off')
        set(sendXrayIn,'Visible','off')
        set(getMetaDataIn,'Visible','off')
        set(sendMetaDataIn,'Visible','off')
        set(sendVideoIn,'Visible','off')
        set(uiAbout3,'Visible','off')
        set(uiAboutCancel3,'Visible','off')
        set(directSubmit0In,'Visible','off')
        set(htextAbout3,'Visible','off')

        set(lblStderror,'Visible','off')
        set(calibCurveCreateIn,'Visible','off')
        set(calibCurveSendIn,'Visible','off')
        set(calibCurveSendDoneIn,'Visible','off')
        set(calibCurveUpdateCoreIn,'Visible','off')
        set(calibCurveSendChooseCoreIn,'Visible','off')
        set(haDens,'Visible','off')
        set(htextCalibStatus,'Visible','off')
        set(standardFoldersIn,'Visible','off')
        set(htextStandardFolders,'Visible','off')
        set(densTable,'Visible','off')
        set(standardGroupIn,'Visible','off')
        set(htextStandardGroup,'Visible','off')
        set(htextKnownDens,'Visible','off')
        set(stdDenSetIn,'Visible','off')
        set(calibCurveIn,'Visible','on')
        set(calibCurveManualIn,'Visible','off')
        set(htextEquationForm,'Visible','off')
        set(htextEquationSlope,'Visible','off')
        set(htextEquationIntercept,'Visible','off')
        set(calibCurveManualSlopeIn,'Visible','off')
        set(calibCurveManualInterceptIn,'Visible','off')

    end

    function resetAxes

        currentRegion = [];
        currentSubRegion = {' '};
        coralName = [];

        % Create worldmap to view cores
        h_map1 = uiaxes(UserFig,'Units','Pixels','Position',figscale*[100 395 450 275],'Color','none','Visible','off','Units','normalized');
        h_map1.InteractionOptions.DatatipsSupported = 'off';
        h_map1.InteractionOptions.ZoomSupported = "off";
        h_map1.InteractionOptions.PanSupported = "off";
        showSampleWorld()
        h_map2 = uiaxes(UserFig,'Units','Pixels','Position',figscale*[100 75 450 275],'Visible','off','Color','none','Units','normalized');
        h_map2.InteractionOptions.DatatipsSupported = 'off';
        h_map2.InteractionOptions.ZoomSupported = "off";
        h_map2.InteractionOptions.PanSupported = "off";

        h_map_cover = uiaxes(UserFig,'Units','Pixels','Position',figscale*[30 40 540 640],'Color',themeColor2,'Visible','on','Units','normalized');
        set(h_map_cover,'Xlim',[0,1],'YLim',[0,1],'XTick',[],'YTick',[],'xcolor',themeColor2,'ycolor',themeColor2)
        patch(h_map_cover,[0,1],[0,1],themeColor2,'EdgeColor','none')
        h_map_cover.InteractionOptions.DatatipsSupported = 'off';
        h_map_cover.InteractionOptions.ZoomSupported = "off";
        h_map_cover.InteractionOptions.PanSupported = "off";
        h_map_cover.Toolbar.Visible = 'off';

        h_preview = uiaxes(UserFig,'Units','Pixels','Position',figscale*[30 40 540 640],'Color',themeColor2,'Visible','off','Units','normalized');
        h_preview.InteractionOptions.DatatipsSupported = 'off';
        h_preview.InteractionOptions.ZoomSupported = "off";
        h_preview.InteractionOptions.PanSupported = "off";
        h_preview.Toolbar.Visible = 'off';

        ha3 = uiaxes(UserFig,'Units','Pixels','Position',[figscale*200,figscale*160,500,figscale*50],'Units','normalized','Visible','off');
        hold(ha3,'on')
        set(ha3,'Xtick',[],'YTick',[],'XLim',[0 1],'YLim',[0 1])
        ha3.InteractionOptions.DatatipsSupported = 'off';
        ha3.InteractionOptions.ZoomSupported = "off";
        ha3.InteractionOptions.PanSupported = "off";
        ha3.Toolbar.Visible = 'off';

    end

% Quit button
QuitIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
    'String',{'Quit CoralCT'},'Visible','on',...
    'Position',figscale*[10,775,110,22],'Units','normalized','BackgroundColor',[255,96,92]./256,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@quit_callback);

% Function for quiting program
    function quit_callback(src,event)
        if coralMenuOpening(UserFig),return,end
        coralMenuConfirmQuit(UserFig,true)
        set(QuitConfirmIn,'Visible','on')
        set(QuitCancelIn,'Visible','on')
        set(QuitIn,'Visible','off')
    end

% Function for deciding not to quit program
    function quitCancel_callback(src,event)
        coralMenuConfirmQuit(UserFig,false)
        set(QuitConfirmIn,'Visible','off')
        set(QuitCancelIn,'Visible','off')
        set(QuitIn,'Visible','on')
    end
    function coralCloseRequest(~,~)
        if coralMenuOpening(UserFig) || (isappdata(UserFig,'CoralBusy') && getappdata(UserFig,'CoralBusy'))
            uialert(UserFig,'Wait for the current operation to finish before quitting.','CoralCT');return
        end
        answer=questdlg('Quit CoralCT? Unfinished edits and unsent changes may be lost.','CoralCT','Quit','Keep working','Keep working');
        if strcmp(answer,'Quit'), quit2_callback([],[]); end
    end

% Function for quiting program
    function quit2_callback(src,event)
        if coralMenuOpening(UserFig),return,end
        if isappdata(UserFig,'CoralBusy') && getappdata(UserFig,'CoralBusy'),quitCancel_callback([],[]);return,end
        try close(cache1)
        catch
        end
        try close(cache2)
        catch
        end
        if ~isempty(figtemp1) && isgraphics(figtemp1),delete(figtemp1);end
        if ~isempty(figtemp2) && isgraphics(figtemp2),delete(figtemp2);end
        if isgraphics(UserFig), delete(UserFig); end
        if strcmp(get(groot,'DefaultFigureVisible'),'off')
            set(groot,'DefaultFigureVisible',originalFigureVisibility)
        end
        moveOn = 1;
    end

% QuitConfirm button
QuitConfirmIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
    'String',{'Yes, close now'},'Visible','off',...
    'Position',figscale*[10,774,150,24],'Units','normalized','BackgroundColor',[255,96,92]./256,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@quit2_callback);

QuitCancelIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
    'String',{'No, keep working'},'Visible','off',...
    'Position',figscale*[165,774,160,24],'Units','normalized','BackgroundColor',[0,202,78]./256,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@quitCancel_callback);

% button to see user profile
userProfileIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'My profile'},'Visible','off',...
    'Position',figscale*[500,660,160,60],'Units','normalized','BackgroundColor',[117, 209, 237]./255,'FontSize',fsize1,'FontName','Arial','Callback',@userProfile);

% initialize tables to display
userTable1 = [];
userTable2 = [];
userTable3 = [];

    function userProfile(src,event)

        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            set(userProfileIn,'Visible','off')
            set(coreDirIn,'Visible','off')
        end

        set(h_preview,'Visible','off')
        delete(h_preview)
        h_preview = uiaxes(UserFig,'Units','Pixels','Position',figscale*[30 40 540 640],'Color',themeColor2,'Visible','off','Units','normalized');
        h_preview.InteractionOptions.DatatipsSupported = 'off';
        h_preview.InteractionOptions.ZoomSupported = "off";
        h_preview.InteractionOptions.PanSupported = "off";
        h_preview.Toolbar.Visible = 'off';

        pause(0.01)

        set(mainMenuIn,'Visible','on')

        set(lblOverwrite,'Visible','off')
        set(lblUploadError,'Visible','off')
        set(lblUploadError2,'Visible','off')
        set(startIn,'Visible','off')
        set(htextLocked,'Visible','off')
        set(regionIn,'Visible','off')
        set(subRegionIn,'Visible','off')
        set(coreIn,'Visible','off')
        set(UserSetIn,'Visible','off')
        set(startIn,'Visible','off')
        set(previewIn,'Visible','off')
        set(htextUser,'Visible','off')
        set(htextSave,'Visible','off')
        set(saveDataIn,'Visible','off')
        try
            set(sectionIn,'Visible','off')
        catch
        end
        set(openLastIn,'Visible','off')
        set(htextsubRegion,'Visible','off')
        set(htextCore,'Visible','off')
        set(htextSection,'Visible','off')
        set(htextRegion,'Visible','off')
        set(coreIn,'Visible','off')
        set(openChooseIn, 'Visible','off')
        set(fileSizePreview,'Visible','off')
        set(dataModeLabel,'Visible','off');
        set(getDataIn,'Visible','off')
        set(SubmitDataIn,'Visible','off')
        set(calibCurveIn,'Visible','off')

        set(h_map_cover,'Visible','on');

        pause(0.01)

        try mget(cache1,'log.csv',strcat(refPath));
        catch
            try
                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
            catch
                try
                    connectTimes = [1 3]/60; % seconds expressed in minutes
                    connectionEstablished = 0;
                    for ij = 1:length(connectTimes)
                        if connectionEstablished == 0
                            if round(60*connectTimes(ij)) == 1
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' second.']
                            else
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' seconds.']
                            end
                            set(lblOverwrite,'Units','Pixels','Visible','on',...
                                'String',{'Error connecting to server.';strcat('Trying again in',waitText)})
                            pause(connectTimes(ij)*60)
                            try
                                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
                                connectionEstablished = 1;
                                set(lblOverwrite,'Visible','off')
                            catch
                            end
                        end
                    end
                    if connectionEstablished == 0
                        zz = abjfl; % if we made it through end of loop, cause an error to display error code below
                    end
                catch
                    set(lblOverwrite,'Visible','on',...
                        'String',{'Error connecting to server. (code 025)';'Please try again later.'})
                    mainMenu([],[]); uialert(UserFig,'CoralCache is unavailable. Please try again.','CoralCT');return
                end
            end
            cd(cache1,'coralct/CoralCache');
            mget(cache1,'log.csv',strcat(refPath));
            close(cache1);
        end
        fid4 = fopen(fullfile(refPath,'log.csv'));
        coresLog = textscan(fid4,'%s %s %s %s %s %s %s %s','Delimiter',',');
        fclose(fid4);
        log_users = coresLog{1};
        log_cores = coresLog{2};
        log_bands = coresLog{4};
        log_conf = coresLog{5};

        delete(fullfile(refPath,'log.csv'))

        % Shared sample accounts may have no agreement score.
        scores_users = {};
        scores_scores = {};
        if sampleScores
            scoreFolder = newLoginStage(tempdir);
            releaseScores = onCleanup(@()removeLoginStage(scoreFolder));
            try
                scoreNet = connectScan(1);
                closeScores = onCleanup(@()coralCloseRemote(scoreNet));
                cd(scoreNet,'coralct/CoralCache')
                mget(scoreNet,'user_agreement_scores.csv',scoreFolder);
                scoreData = coralReadTable(fullfile(scoreFolder,'user_agreement_scores.csv'),2);
                scores_users = scoreData(:,1);
                scores_scores = scoreData(:,2);
            catch
                % Missing agreement scores do not affect the user's history.
            end
        end

        log_bands_double = str2double(log_bands(2:end));
        log_conf_double = str2double(log_conf(2:end));

        log_conf_double(log_conf_double==0.001) = NaN;

        user_rows = find(strcmp(log_users,saveFileName));
        unq_cores = unique(log_cores(user_rows));
        num_cores = length(unq_cores);
        num_bands = 0;
        unq_core_bands = NaN(num_cores,1);
        core_conf = NaN(num_cores,1);

        scores_row = find(strcmp(scores_users,saveFileName));
        my_score = scores_scores(scores_row);

        for ia = 1:num_cores
            this_core_rows = find(strcmp(log_cores(user_rows),unq_cores(ia)));
            [unq_core_bands(ia), loc] = max(log_bands_double(user_rows(this_core_rows)-1));
            num_bands = num_bands+unq_core_bands(ia);
            core_conf(ia) = log_conf_double(user_rows(this_core_rows(loc))-1);
        end

        if isempty(my_score), my_score = {'N/A'}; end
        userTable1_prep = table([{saveFileName}; {num2str(num_cores)}; {num2str(num_bands)}; my_score]);
        userTable1_prep.Properties.RowNames = {'Username'; 'Cores processed'; 'Bands processed'; 'Inter-user agreement score'};
        userTable1_prep.Properties.VariableNames = {' '};

        userTable1 = coralUi(@uitable,figscale,12,UserFig,'Data',userTable1_prep,'Position',figscale*[100 505 300 160],...
            'Visible','on','Units','normalized');
        userStyle1 = uistyle('HorizontalAlignment','center');
        addStyle(userTable1,userStyle1,'table','')
        userStyle2 = uistyle('FontWeight','bold');
        addStyle(userTable1,userStyle2,'table','')

        userTable2_prep = table(sprintfc('%9.0f',round(unq_core_bands)), sprintfc('%9.1f',round(core_conf*10)/10));
        userTable2_prep.Properties.RowNames = unq_cores;
        userTable2_prep.Properties.VariableNames = {'Bands','Confidence score'};

        userTable2 = coralUi(@uitable,figscale,12,UserFig,'Data',userTable2_prep,'Position',figscale*[500 205 300 460],...
            'Visible','on','Units','normalized');
        userStyle1 = uistyle('HorizontalAlignment','center');
        addStyle(userTable2,userStyle1,'table','')
        userStyle2 = uistyle('FontWeight','bold');
        addStyle(userTable2,userStyle2,'table','')

    end

% option for manual input of density equation
calibCurveManualIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
    'String',{'... or manually enter';'density calibration equation'},'Visible','off',...
    'Position',figscale*[705,420,200,60],'Units','normalized','BackgroundColor',[255, 199, 69]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@calibCurveManual);

htextEquationForm = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',{'Enter equation in form:';'HU = (g cm^-3)*slope+intercept'},'Visible','off',...
    'Position',figscale*[740,600,200,50],'Units','normalized','BackgroundColor','none','ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial');

htextEquationSlope = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Slope','Visible','off',...
    'Position',figscale*[750,550,80,25],'Units','normalized','BackgroundColor','none','ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial');

htextEquationIntercept = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Intercept','Visible','off',...
    'Position',figscale*[850,550,80,25],'Units','normalized','BackgroundColor','none','ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial');

calibCurveManualSlopeIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit',...
    'String','','Visible','off',...
    'Position',figscale*[750,510,80,40],'Units','normalized','BackgroundColor','white','FontSize',fsize1-4*figscale,'FontName','Arial');

calibCurveManualInterceptIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit',...
    'String','','Visible','off',...
    'Position',figscale*[850,510,80,40],'Units','normalized','BackgroundColor','white','FontSize',fsize1-4*figscale,'FontName','Arial');

%puts text on telling you to select your region
htextStandardGroup = coralUi(@uicontrol,figscale,[13 680 610 250 25],UserFig,'Style','text','String','Select standard group:','Visible','off',...
    'Position',figscale*[680,610,160,25],'Units','normalized','BackgroundColor','none','ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial');

standardGroupIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','popupmenu',...
    'Position',figscale*[680,575,250,35],'Units','normalized',...
    'String','Select standard group...','Visible','off',...
    'Callback',@chosenStdGroup);


doingManualDensCalib = 0;
    function calibCurveManual(src,event)

        set(calibCurveManualIn,'Visible','off')
        set(htextEquationForm,'Visible','on')
        set(htextEquationSlope,'Visible','on')
        set(htextEquationIntercept,'Visible','on')
        set(calibCurveManualSlopeIn,'Visible','on')
        set(calibCurveManualInterceptIn,'Visible','on')
        set(htextStandardGroup,'Visible','off')
        set(standardGroupIn,'Visible','off')
        set(calibCurveSendIn,'Visible','on')
        set(calibCurveSendChooseCoreIn,'Visible','on')
        set(calibCurveSendDoneIn,'Visible','on')
        set(calibCurveUpdateCoreIn,'Visible','on')
        doingManualDensCalib = 1;

    end

stdGroups = [];
htextStandardFolders = [];
standardFoldersIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','popupmenu',...
            'Position',figscale*[680,490,250,35],'Units','normalized',...
            'String','Select standard...','Visible','off','Callback',@chosenStdFolder);

htextStandardFolders = coralUi(@uicontrol,figscale,[13 680 525 250 25],UserFig,'Style','text','String','Select standard:','Visible','off',...
            'Position',figscale*[660,525,150,25],'Units','normalized','BackgroundColor','none','ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial');

htextKnownDens = [];
stdDenSetIn = [];
densTable0 = [];
densTable = [];
densValues = [];
densNames = [];
firstStd = 1;
stdGroupsNum = [];

    function chosenStdGroup(src,event)
        groupChoice = coralActionIndex(src);
        if groupChoice == 0, return, end
        set(htextStandardFolders,'Visible','off')
        set(calibCurveCreateIn,'Visible','off')
        set(htextKnownDens,'Visible','off')
        set(stdDenSetIn,'Visible','off')
        set(calibCurveManualIn,'Visible','off')
        set(htextEquationForm,'Visible','off')
        set(htextEquationSlope,'Visible','off')
        set(htextEquationIntercept,'Visible','off')
        set(calibCurveManualSlopeIn,'Visible','off')
        set(calibCurveManualInterceptIn,'Visible','off')
        pause(0.01)

        set(standardFoldersIn,'Visible','off')
        pause(0.01)

        stdGroupsNum = groupChoice;
        firstStd = 1;
        densValues = [];
        densNames = [];
        densTable0 = table([],[]);
        densTable0.Properties.VariableNames = {'standard','density'};

        if exist('densTable')
            delete(densTable)
        end
        densTable = coralUi(@uitable,figscale,12,UserFig,'Data',densTable0,'Position',figscale*[150 550 200 25*(size(densTable0,1)+1)],...
            'Visible','on','Units','normalized');

        try close(cache2)
        catch
        end
        try cache2 = sftp(ftp_ip2,ftp_user2,"Password",ftp_password); %
            cd(cache2,strcat('coralct/hd1/standards/',stdGroups{stdGroupsNum},'/'))
            dirStdFolders = dir(cache2);
            stdFolders = cell(numel(dirStdFolders),1);
            for jjj = 1:length(dirStdFolders)
                stdFolders{jjj} = dirStdFolders(jjj).name;
            end
        catch
            connectTimes = [1 3]/60; % minutes
            connectionEstablished = 0;
            for ij = 1:length(connectTimes)
                if connectionEstablished == 0
                    if round(60*connectTimes(ij)) == 1
                        waitText = [' ',num2str(round(60*connectTimes(ij))),' second.']
                    else
                        waitText = [' ',num2str(round(60*connectTimes(ij))),' seconds.']
                    end
                    set(htextCalibStatus,'Visible','on',...
                        'String',{'Error connecting to server.';strcat('Trying again in',waitText)},...
                        'Units','normalized')
                    pause(connectTimes(ij)*60)
                    try
                        cache2 = sftp(ftp_ip2,ftp_user2,"Password",ftp_password); %
                        cd(cache2,strcat('coralct/hd1/standards/',stdGroups{stdGroupsNum},'/'))
                        dirStdFolders = dir(cache2);
                        stdFolders = cell(numel(dirStdFolders),1);
                        for jjj = 1:length(dirStdFolders)
                            stdFolders{jjj} = dirStdFolders(jjj).name;
                        end
                        connectionEstablished = 1;
                        set(htextCalibStatus,'Visible','off')
                    catch
                    end
                end
            end
            if ~connectionEstablished
                doingDensCalib=0; set(calibCurveCreateIn,'Enable','on')
                set(htextCalibStatus,'Visible','on','String','Connection failed. Please try again.'); return
            end
        end

        set(htextStandardFolders,'Visible','on')
        coralShowActions(standardFoldersIn,'Select standard...',stdFolders,false)

    end

    function addDensToList(src,event)
        if standardFoldersIn.Value == 1 || ~isequal(src,stdDenSetIn), return, end
        typedDensity=str2double(stdDenSetIn.String);
        if ~isscalar(typedDensity) || ~isreal(typedDensity) || ~isfinite(typedDensity)
            set(htextCalibStatus,'Visible','on','String','Enter a single finite density.');return
        end
        set(htextCalibStatus,'Visible','off')
        if firstStd == 1
            densNames = standardFoldersIn.String{standardFoldersIn.Value};
        else
            densNames = [densNames;string(standardFoldersIn.String{standardFoldersIn.Value})];
        end
        densValues = [densValues;typedDensity];
        if firstStd == 1
            densTable0 = table({densNames},{densValues});
        else
            densTable0 = table(densNames,densValues);
        end
        densTable0.Properties.VariableNames = {'standard','density'};
        delete(densTable)
        densTable = coralUi(@uitable,figscale,12,UserFig,'Data',densTable0,'Position',figscale*[150 550 200 24*(size(densTable0,1)+1)],...
                'Visible','on','Units','normalized');

        firstStd = 0;
        % Return to the prompt after recording this density.
        set(standardFoldersIn,'Value',1,'UserData',1)
        set([htextKnownDens stdDenSetIn],'Visible','off')
        if size(densTable0,1) > 1
            set(calibCurveCreateIn,'Visible','on')
        end

    end


    function chosenStdFolder(src,event)
        if coralActionIndex(src) == 0, return, end
        try delete(htextKnownDens)
        catch
        end
        htextKnownDens = coralUi(@uicontrol,figscale,14,UserFig,'Style','text','String',sprintf('Known density (g / cubic cm):'),'Visible','on',...
            'Position',figscale*[670,430,200,25],'Units','normalized','BackgroundColor','none','ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial');

        try delete(stdDenSetIn)
        catch
        end
        stdDenSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit','Visible','on',...
            'Position',figscale*[680,405,100,25],'Units','normalized','Callback', @addDensToList);

    end

haDens = [];

thisFit = [];
doingDensCalib = 0;

htextCalibStatus = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','','Visible','off',...
            'Position',figscale*[650,330,250,40],'Units','normalized','BackgroundColor','none','ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial');

calibPlot = [];
calibLine = [];
calibText = [];
    function densCurveMake(src,event)

        set(calibCurveCreateIn,'Enable','off')
        pause(0.01)

        doingDensCalib = 1;

        HUs = NaN(size(densValues));

        for iDens = 1:length(densValues)

            try close(cache2)
            catch
            end
            try
                cache2 = sftp(ftp_ip2,ftp_user2,"Password",ftp_password); %
                cd(cache2,strcat('coralct/hd1/standards/',stdGroups{stdGroupsNum},'/',densNames(iDens)));
                mget(cache2,'dicoms.zip',fullfile(selpath,'my_corals','standards'));
            catch
                connectTimes = [1 3]/60; % minutes
                connectionEstablished = 0;
                for ij = 1:length(connectTimes)
                    if connectionEstablished == 0
                        if round(60*connectTimes(ij)) == 1
                            waitText = [' ',num2str(round(60*connectTimes(ij))),' second.']
                        else
                            waitText = [' ',num2str(round(60*connectTimes(ij))),' seconds.']
                        end
                        set(htextCalibStatus,'Visible','on',...
                            'String',{'Error connecting to server.';strcat('Trying again in',waitText)},...
                            'Units','normalized')
                        pause(connectTimes(ij)*60)
                        try
                            cache2 = sftp(ftp_ip2,ftp_user2,"Password",ftp_password); %
                            cd(cache2,strcat('coralct/hd1/standards/',stdGroups{stdGroupsNum},'/',densNames(iDens)));
                            mget(cache2,'dicoms.zip',fullfile(selpath,'my_corals','standards'));
                            connectionEstablished = 1;
                            set(htextCalibStatus,'Visible','off')
                        catch
                        end
                    end
                end
            if ~connectionEstablished
                doingDensCalib=0; set(calibCurveCreateIn,'Enable','on')
                set(htextCalibStatus,'Visible','on','String','Connection failed. Please try again.'); return
            end
            end

            set(htextCalibStatus,'Visible','on','String',sprintf('Working on standard %s',densNames(iDens)))

            fileOpen = fullfile(selpath,'my_corals','standards','dicoms');
            if exist(fullfile(selpath,'my_corals','standards','dicoms'),'dir')
                rmdir(fullfile(selpath,'my_corals','standards','dicoms'),'s')
            end
            unzip(fullfile(selpath,'my_corals','standards','dicoms.zip'),fullfile(selpath,'my_corals','standards','dicoms'))

            ha3 = uiaxes(UserFig,'Units','Pixels','Position',figscale*[715,40,250,60],'Units','normalized','Visible','on');
            ha3.InteractionOptions.DatatipsSupported = 'off';
            ha3.InteractionOptions.ZoomSupported = "off";
            ha3.InteractionOptions.PanSupported = "off";
            ha3.Toolbar.Visible = 'off';
            hold(ha3,'on')
            set(ha3,'Xtick',[],'YTick',[],'XLim',[0 1],'YLim',[0 1])
            set(ha3,'Visible','on')
            try
                loadData
            catch
                if isgraphics(ha3), delete(ha3), end
                doingDensCalib=0; set(calibCurveCreateIn,'Enable','on')
                set(htextCalibStatus,'Visible','on','String','Cannot load standard. Check the DICOM series and spacing.');return
            end
            gen = 'Porites';
            chooseCoreFilter
            buildCore
            HU2dens = [1,0];
            volumeDensity
            HUs(iDens) = densityWholeCore;
            doingDensCalib = 0;
            set(ha3,'Visible','off')
            delete(ha3)

        end

        set(htextCalibStatus,'Visible','off')

        haDens = uiaxes(UserFig,'Units','Pixels','Position',figscale*[80,80,400,300],'Units','normalized','Color','white','xcolor','k','ycolor','k');
        calibPlot = plot(haDens,densValues,HUs,'ko','LineWidth',2,'MarkerSize',10);
        hold(haDens,'on')
        thisFit = polyfit(densValues,HUs,1);
        calibLine = plot(haDens,[min(densValues),max(densValues)],[min(densValues),max(densValues)]*thisFit(1)+thisFit(2),'r-','LineWidth',2);
        ylabel(haDens,'Hounsfield Units (HU)')
        xlabel(haDens,'Known density (g cm^{-3})')
        set(haDens,'FontSize',fsize1)
        calibText = text(haDens,0.05,0.9,sprintf('HU = %.1f x g cm^{-3} + %.1f',thisFit(1),thisFit(2)),'units','normalized','FontSize',fsize1-2+fsizeAdd);

        set(calibCurveSendIn,'Visible','on')
        set(calibCurveSendChooseCoreIn,'Visible','on')
        set(calibCurveSendDoneIn,'Visible','on')
        set(calibCurveUpdateCoreIn,'Visible','on')

    end

core4calibEqn = [];
    function net=coralSectionNet(catalog,textIndex)
        [accountNo,folderOnServer]=coralScanRemote(catalog,textIndex);
        net=connectScan(accountNo);
        try cd(net,folderOnServer);
        catch connectionError
            coralCloseRemote(net)
            rethrow(connectionError)
        end
    end

    function [net,work,snapshot,catalog,guard]=coralEditStart()
        work=newLoginStage(tempdir);
        net=sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
        guard=onCleanup(@()coralEditEnd(net,work));
        cd(net,'coralct/CoralCache')
        mget(net,'coral_directory_master.txt',work);
        snapshot=fullfile(work,'coral_directory_master.txt');
        catalog=coralCatalogRead(snapshot);
        assert(isstruct(catalog) && size(catalog.data,2)==14 && size(catalog.textdata,1)==size(catalog.data,1)+1,...
            'CoralCT:Directory','Cannot verify the CoralCache directory.')
        mkdir(fullfile(work,'new'))
    end

    function coralCommitCatalog(net,work,snapshot,catalog)
        pathOut=fullfile(work,'new','coral_directory_master.txt');
        coralMakeCatalog(catalog,pathOut)
        coralPutVerified(net,pathOut,false,{snapshot});
        coralRefreshLocal(pathOut)
    end

    function coralRefreshLocal(pathOut)
        try
            copyfile(pathOut,fullfile(selpath,'my_corals','coral_directory_master.txt'),'f');
        catch
            warning('CoralCT:Refresh','Catalog saved remotely. Refresh the local catalog at sign-in.')
        end
    end

    function coralExportLatest(catalog,textIndex)
        net=coralSectionNet(catalog,textIndex);
        release=onCleanup(@()coralCloseRemote(net));
        results=coralResults(net,saveFileName);
        assert(~isempty(results),'CoralCT:MissingResult','No dated CSV for this account.')
        latest=results{1}; % Sorted by day, then by same-day revision.
        stage=newLoginStage(tempdir); done=onCleanup(@()removeLoginStage(stage));
        coralLeaf(latest);
        mget(net,latest,stage);
        m=coralAnnualRows(fullfile(stage,latest));
        stamp=catalog.data(textIndex-1,7); mo=catalog.data(textIndex-1,6);
        monthName='';
        if isfinite(mo) && mo>=1 && mo<=12, monthName=datestr(datetime(1,mo,1),'mmmm');end
        assert(all(diff(m(:,2))==-1),'CoralCT:Chronology','Nonconsecutive CSV years require review.')
        makeLiPD(catalog.textdata{textIndex,10},catalog.textdata{textIndex,8},flipud(m(:,4)),...
          10*flipud(m(:,5)),10*flipud(m(:,6)),10*flipud(m(:,7)),10*flipud(m(:,8)),m(1,2),stamp,monthName,catalog,textIndex)
    end

    function targets=coralCalibrationRows(d)
        rawInput=calibCurveSendChooseCoreIn.String;
        if iscell(rawInput), rawInput=rawInput{1};end
        parts=strsplit(strtrim(rawInput),'/','CollapseDelimiters',false);
        assert(numel(parts)<=2 && ~isempty(parts{1}),'CoralCT:Name','Enter a core or core/section.')
        targets=find(strcmp(d.textdata(2:end,1),parts{1}))+1;
        if numel(parts)==2, targets=targets(strcmp(d.textdata(targets,2),parts{2}));end
        assert(~isempty(targets) && numel(unique(d.textdata(targets,2)))==numel(targets),...
            'CoralCT:Section','Core or section missing or ambiguous.')
        for ii=targets(:)'
            assert(coralOwner(d,ii,saveFileName,admin),'CoralCT:Access','Only an owner or administrator can recalibrate this section.')
        end
    end
    function densCurveSendChooseCore(src,event)

        try
            coralCalibrationRows(coralDir);
            set(htextCalibStatus,'Visible','off')
            set(calibCurveSendIn,'Enable','on')
        catch reason
            set(htextCalibStatus,'Visible','on','String',coralIssue(reason))
            set(calibCurveSendIn,'Enable','off')
        end

    end

    function densCurveSendDone(src,event)

        set(htextCalibStatus,'Visible','off')
        delete(calibPlot)
        delete(calibLine)
        delete(calibText)
        set(calibCurveCreateIn,'Enable','on')
        mainMenu

    end

    function densCurveSend(src,event)

        set([calibCurveSendIn calibCurveSendDoneIn],'Enable','off')
        setappdata(UserFig,'CoralBusy',true)
        freeCalibrationBusy=onCleanup(@()coralFreeBusy(UserFig));
        try
            if doingManualDensCalib==1
                thisFit=[str2double(calibCurveManualSlopeIn.String),str2double(calibCurveManualInterceptIn.String)];
            end
            assert(isnumeric(thisFit) && isreal(thisFit) && numel(thisFit)==2 && all(isfinite(thisFit)) && thisFit(1)~=0,...
                'CoralCT:Calibration','Enter two finite numbers and a nonzero slope.')
            [calNet,calWork,calBase,calDir,calRelease]=coralEditStart();
            calRows=coralCalibrationRows(calDir);
            if numel(calRows)>1
                answer=questdlg(sprintf('Apply the equation to all %d sections?',numel(calRows)),'Calibration','Apply','Cancel','Cancel');
                assert(strcmp(answer,'Apply'),'CoralCT:Cancel','No calibration changes made.')
            end
            set(htextCalibStatus,'Visible','on','String','Checking calibration and existing results...');drawnow nocallbacks
            netList={}; paths={}; originals={}; calCleanup=cell(size(calRows));
            for kkCal=1:numel(calRows)
                calRow=calRows(kkCal);
                calDir.data(calRow-1,10:11)=reshape(thisFit,1,2);
                if calibCurveUpdateCoreIn.Value
                    outNet=coralSectionNet(calDir,calRow);
                    calCleanup{kkCal}=onCleanup(@()coralCloseRemote(outNet));
                    names=coralResults(outNet,'');
                    knownOutputs=dir(outNet);
                    csvNames={knownOutputs.name};
                    possible=startsWith(csvNames,'calcification_output_') & endsWith(csvNames,'.csv');
                    assert(all(ismember(csvNames(possible),names)),'CoralCT:CSV','Unrecognized result filename. No calibration sent.')
                    folder=fullfile(calWork,num2str(kkCal));mkdir(folder);mkdir(fullfile(folder,'new'))
                    for fileNo=1:numel(names)
                        leaf=names{fileNo}; coralLeaf(leaf);
                        mget(outNet,leaf,folder);
                        originalPath=fullfile(folder,leaf);
                        newPath=fullfile(folder,'new',leaf);
                        coralRecalibrate(originalPath,newPath,thisFit);
                        netList{end+1}=outNet; paths{end+1}=newPath; originals{end+1}=originalPath;
                    end
                end
            end
            checkedPath=fullfile(calWork,'new','coral_directory_master.txt');
            coralMakeCatalog(calDir,checkedPath)
            coralCheckFile(calNet,'coral_directory_master.txt',calBase)
            coralPublish([netList {calNet}],[paths {checkedPath}],false,[originals {calBase}])
            coralRefreshLocal(checkedPath)
            coralDir=calDir;
            set(htextCalibStatus,'Visible','on','String',sprintf('Updated %d section(s) and %d output(s).',numel(calRows),numel(paths)))
            set(calibCurveSendChooseCoreIn,'String',{'Enter core name here'});
        catch reason
            set(htextCalibStatus,'Visible','on','String',coralIssue(reason))
        end
        set(calibCurveSendIn,'Enable','on')
        set(calibCurveSendDoneIn,'Enable','on')

    end

calibCurveSendIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton','Enable','off',...
    'String',{'Add calibration';'equation to directory'},'Visible','off',...
    'Position',figscale*[880,150,200,60],'Units','normalized','BackgroundColor',[0.46, 0.82, 0.93],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@densCurveSend);

calibCurveUpdateCoreIn = coralUi(@uicheckbox,figscale,13,UserFig,'Text',{'Update output files';'for this core'},...
                'Value',0,'Position',figscale*[660,100,180,50],'Visible','off',...
                'FontSize',fsize1-2+fsizeAdd*figscale,'FontName','Arial','FontColor',themeColor3);

calibCurveSendDoneIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
    'String',{'Done with';'calibration equations'},'Visible','off',...
    'Position',figscale*[880,60,200,60],'Units','normalized','BackgroundColor',[0.46, 0.82, 0.93],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@densCurveSendDone);

calibCurveSendChooseCoreIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit',...
    'String',{'Enter core name here'},'Visible','off',...
    'Position',figscale*[660,160,180,40],'Units','normalized','BackgroundColor','white','FontSize',fsize1-4,'FontName','Arial','Callback',@densCurveSendChooseCore);

calibCurveCreateIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
    'String',{'Process density';'calibration curve'},'Visible','off',...
    'Position',figscale*[660,250,140,60],'Units','normalized','BackgroundColor',[0.15, 0.67, 0.82],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@densCurveMake);

calibCurveIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'CT density';'calibrations'},'Visible','off',...
    'Position',figscale*[340,730,140,60],'Units','normalized','BackgroundColor',[0, 150, 194]./255,'FontSize',fsize1,'FontName','Arial','Callback',@densCurve);

lblStderror = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Error finding standards','Visible','off',...
    'Position',figscale*[680,610,160,25],'Units','normalized','BackgroundColor','none','ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial');

    function densCurve(src,event)

        set(mainMenuIn,'Visible','on')
        % Turn visibility off for all the core-selection drop-down menus
        set(startIn,'Visible','off')
        set(htextLocked,'Visible','off')
        set(regionIn,'Visible','off')
        set(subRegionIn,'Visible','off')
        set(coreIn,'Visible','off')
        set(UserSetIn,'Visible','off')
        set(startIn,'Visible','off')
        set(previewIn,'Visible','off')
        set(htextUser,'Visible','off')
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            set(userProfileIn,'Visible','off')
            set(coreDirIn,'Visible','off')
        end
        set(htextSave,'Visible','off')
        set(saveDataIn,'Visible','off')
        try
            set(sectionIn,'Visible','off')
        catch
        end
        set(openLastIn,'Visible','off')
        set(htextsubRegion,'Visible','off')
        set(htextCore,'Visible','off')
        set(htextSection,'Visible','off')
        set(htextRegion,'Visible','off')
        set(coreIn,'Visible','off')
        set(openChooseIn, 'Visible','off')
        set(fileSizePreview,'Visible','off')
        set(dataModeLabel,'Visible','off');
        set(getDataIn,'Visible','off')
        set(SubmitDataIn,'Visible','off')
        set(calibCurveIn,'Visible','off')
        %uistack(uiAbout3,'top')
        set(htextLink4,'Visible','on')
        set(calibCurveManualIn,'Visible','on')
        set(htextStandardGroup,'Visible','on','String','Loading options...')

        pause(0.01)

        set(h_map_cover,'Visible','on','Color',themeColor2,'xcolor',themeColor2,'ycolor',themeColor2);
        patch(h_map_cover,[0,1],[0,1],[1 1 1],'EdgeColor','none')

        pause(0.01)

        try close(cache2)
        catch
        end
        try cache2 = sftp(ftp_ip2,ftp_user2,"Password",ftp_password); %
            cd(cache2,'coralct/hd1/standards/')
            dirStd = dir(cache2);
            stdGroups = cell(numel(dirStd),1);
            for jj = 1:length(dirStd)
                stdGroups{jj} = dirStd(jj).name;
            end
            coralShowActions(standardGroupIn,'Select standard group...',stdGroups,false)
            set(htextStandardGroup,'Visible','on','String','Select standard group:')
        catch
            set(lblStderror,'Visible','on')
        end

    end

sortColumn  = 12;
ascendDescend = 'descend';
observer_num = [];

coreDirIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Core directory'},'Visible','off',...
    'Position',figscale*[500,730,160,60],'Units','normalized','BackgroundColor',[38, 171, 209]./255,'FontSize',fsize1,'FontName','Arial','Callback',@coreDirectory);

% function to display core directory
    function coreDirectory(src,event)

        lblLoadingDir = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Loading..','BackgroundColor','none',...
            'Position',figscale*[350,655,300,35],'FontSize',fsize1,'FontName','Arial','Units','normalized',...
            'ForegroundColor','k');

        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            set(userProfileIn,'Visible','off')
            set(coreDirIn,'Visible','off')
        end
        pause(0.01)

        set(mainMenuIn,'Visible','on')

        set(h_preview,'Visible','off')
        delete(h_preview)
        h_preview = uiaxes(UserFig,'Units','Pixels','Position',figscale*[30 40 540 640],'Color',themeColor2,'Visible','off','Units','normalized');
        h_preview.InteractionOptions.DatatipsSupported = 'off';
        h_preview.InteractionOptions.ZoomSupported = "off";
        h_preview.InteractionOptions.PanSupported = "off";
        h_preview.Toolbar.Visible = 'off';
        set(lblOverwrite,'Visible','off')
        set(lblUploadError,'Visible','off')
        set(lblUploadError2,'Visible','off')
        set(startIn,'Visible','off')
        set(htextLocked,'Visible','off')
        set(regionIn,'Visible','off')
        set(subRegionIn,'Visible','off')
        set(coreIn,'Visible','off')
        set(UserSetIn,'Visible','off')
        set(startIn,'Visible','off')
        set(previewIn,'Visible','off')
        set(htextUser,'Visible','off')
        set(htextSave,'Visible','off')
        set(saveDataIn,'Visible','off')
        try
            set(sectionIn,'Visible','off')
        catch
        end
        set(openLastIn,'Visible','off')
        set(htextsubRegion,'Visible','off')
        set(htextCore,'Visible','off')
        set(htextSection,'Visible','off')
        set(htextRegion,'Visible','off')
        set(coreIn,'Visible','off')
        set(openChooseIn, 'Visible','off')
        set(fileSizePreview,'Visible','off')
        set(dataModeLabel,'Visible','off');
        set(getDataIn,'Visible','off')
        set(SubmitDataIn,'Visible','off')
        set(calibCurveIn,'Visible','off')

        set(h_map_cover,'Visible','on');

        pause(0.01)

        try

        % try mget(cache1,'coral_directory_citations.txt',fullfile(selpath,'my_corals'));
        %     citationDir = importdata(fullfile(selpath,'my_corals','coral_directory_citations.txt'));
        % catch
        %     try
        %         cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
        %     catch
        %         try
        %             connectTimes = [1,2,3,5,10,60,60*12]; % minutes
        %             connectionEstablished = 0;
        %             for ij = 1:length(connectTimes)
        %                 if connectionEstablished == 0
        %                     if connectTimes(ij) == 1
        %                         waitText = [' ',num2str(connectTimes(ij)),' minute.']
        %                     else
        %                         waitText = [' ',num2str(connectTimes(ij)),' minutes.']
        %                     end
        %                     set(lblLoadingDir,'Units','Pixels','Visible','on',...
        %                         'String',{'Error connecting to server.';strcat('Trying again in',waitText)})
        %                     pause(connectTimes(ij)*60)
        %                     try
        %                         cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
        %                         connectionEstablished = 1;
        %                         set(lblLoadingDir,'Visible','off')
        %                     catch
        %                     end
        %                 end
        %             end
        %             if connectionEstablished == 0
        %                 zz = abjfl; % if we made it through end of loop, cause an error to display error code below
        %             end
        %         catch
        %             set(lblLoadingDir,'Visible','on',...
        %                 'String',{'Error connecting to server. (code 026)';'Please try again later.'})
        %             while 1==1
        %                 pause
        %             end
        %         end
        %     end
        % 
        %     cd(cache1,'coralct/CoralCache');
        %     mget(cache1,'coral_directory_citations.txt',fullfile(selpath,'my_corals'));
        %     close(cache1);
        %     citationDir = importdata(fullfile(selpath,'my_corals','coral_directory_citations.txt'));
        % end

        citationTableText = cell2table(coralDir.textdata(:,[1,2,8:9]));
        citationTableText.Properties.VariableNames = table2cell(citationTableText(1,:));
        citationTableText(1,:) = [];
        piece0 = strcat(' / ',table2cell(citationTableText(:,2)));
        piece0(strcmp(piece0,' /')) = {''};
        citationTableText.Properties.RowNames = strcat(table2cell(citationTableText(:,1)),piece0);
        
        coreTableText = cell2table(coralDir.textdata);
        coreTableNumeric = array2table(coralDir.data);

        coreTableText.Properties.VariableNames = table2cell(coreTableText(1,:));
        coreTableNumeric.Properties.VariableNames = table2cell(coreTableText(1,[11:24]));
        coreTableText(1,:) = [];

        userTable3_prep = [coreTableText(:,3:5), coreTableNumeric(:,[3:9,12])];
        userTable3_prep.Properties.VariableNames{2} = 'sub region';
        userTable3_prep.Properties.VariableNames{6} = 'depth (m)';
        userTable3_prep.Properties.VariableNames{9} = 'file size (MB)';
        userTable3_prep.Properties.VariableNames{10} = 'access level';
        piece0 = strcat(' / ',table2cell(coreTableText(:,2)));
        piece0(strcmp(piece0,' /')) = {''};
        userTable3_prep.Properties.RowNames = strcat(table2cell(coreTableText(:,1)),piece0);
      
        try mget(cache1,'log.csv',strcat(refPath));
        catch
            cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password); % make sure we can connect to sftp server 1
            cd(cache1,'coralct/CoralCache');
            mget(cache1,'log.csv',strcat(refPath));
            close(cache1);
        end
        fid4 = fopen(fullfile(refPath,'log.csv'));
        coresLog = textscan(fid4,'%s %s %s %s %s %s %s %s','Delimiter',',');
        fclose(fid4);
        log_users = coresLog{1};
        log_cores = coresLog{2};
        log_bands = coresLog{4};
        log_conf = coresLog{5};
        piece0 = strcat('_',table2cell(coreTableText(:,2)));
        piece0(strcmp(piece0,'_')) = {''};
        corenames = strcat(table2cell(coreTableText(:,1)),piece0);
        [observer_num,mean_conf]=coralConfidence(corenames,log_users,log_cores,log_conf);

        userTable3_prep.observers = observer_num;
        userTable3_prep.confidence = mean_conf;

        delete(fullfile(refPath,'log.csv'))

        dontPrint = 0;
        if min(strcmp(citationTableText.Properties.RowNames,userTable3_prep.Properties.RowNames)) == 0
            % something is wrong
            dontPrint = 1;
        else
            userTable3_prep.citation = citationTableText.citation;
            userTable3_prep.acknowledgement = citationTableText.acknowledgement;
        end

        % round depths
        userTable3_prep(:,6) = round(userTable3_prep(:,6).*10)./10;

        userTable3_final = [userTable3_prep(:,12:15), userTable3_prep(:,1:11)];

        [vals, idx_tab4] = sortrows([userTable3_final(:,12),userTable3_final(:,11)],{'year','month'},{'descend','descend'});
        userTable3_final = userTable3_final(idx_tab4,:);
        observer_num = observer_num(idx_tab4);

        if dontPrint == 0
            userTable3 = coralUi(@uitable,figscale,12,UserFig,'Data',userTable3_final,'Position',figscale*[50 50 1000 650],...
                'Visible','on','Units','normalized');

            set(userTable3,'CellSelectionCallback',@tableSelCallback);

            cmap_obs =       flipud([0.8575    0.9443    0.7258
                0.7165    0.8965    0.6706
                0.5711    0.8479    0.6422
                0.4443    0.7922    0.6399
                0.3642    0.7277    0.6430
                0.3214    0.6597    0.6383
                0.2947    0.5918    0.6264
                0.2722    0.5253    0.6113
                0.2528    0.4593    0.5967
                0.2421    0.3916    0.5830]);

            for ie = 1:length(observer_num)
                this_col = observer_num(ie)+1;
                if this_col > 10
                    this_col = 10;
                end
                l_col = uistyle("BackgroundColor",cmap_obs(this_col,:));
                addStyle(userTable3,l_col,"cell",[ie,1])
            end
        end
        lCol_t = uistyle("FontColor",[0, 102, 204]./256);
        addStyle(userTable3,lCol_t,"column",3)
        catch
        end

        set(lblLoadingDir,'Visible','off')
        
    end

    % function for hyperlinks in core directory table
    function tableSelCallback(hObject,eventData)
        % get all links/cells from the table
        links        = get(hObject,'Data');
        % assuming single column so just need the first index to get the
        % selected link/cell
        if eventData.Indices(1) > 0 && eventData.Indices(2) == 3
            selectedLink = links{eventData.Indices(1),eventData.Indices(2)};
            web(selectedLink,'-browser')
            % % build the url - find where in the string we have http
            % strtHttpIdx = strfind(selectedLink,'http');
            % % if non-empty index for http, then find where the url end
            % if ~isempty(strtHttpIdx)
            %     % we know that the > terminates the url so find all indices to this
            %     % character
            %     bracketIdcs = strfind(selectedLink,'>');
            %     % we just want the one index that corresponds to that which is greater
            %     % than the index for http; note how we subtract one since our url does
            %     % not include '>' only the last character before it
            %     endHttpIdx  = bracketIdcs(find(bracketIdcs>strtHttpIdx,1))-1;
            %     % open the url in the browser
            %     web(selectedLink(strtHttpIdx:endHttpIdx),'-browser');
            % end
        end
        if length(eventData.Indices(:,1)) > 1

            set(userTable3,'Visible','off')

            lblLoadingDir = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Loading..','BackgroundColor','none',...
            'Position',figscale*[350,655,300,35],'FontSize',fsize1,'FontName','Arial','Units','normalized',...
            'ForegroundColor','k');
            pause(0.01)

            if sortColumn == eventData.Indices(1,2)
                if strcmp(ascendDescend,'ascend')
                    ascendDescend = 'descend';
                else
                    ascendDescend = 'ascend';
                end
            else
                sortColumn = eventData.Indices(1,2);
            end
            [userTable3.Data,idx_tab] = sortrows(userTable3.Data, sortColumn, ascendDescend);
            observer_num = observer_num(idx_tab);
            removeStyle(userTable3);

            if sortColumn==1
                cmap_obs =       flipud([0.8575    0.9443    0.7258
                    0.7165    0.8965    0.6706
                    0.5711    0.8479    0.6422
                    0.4443    0.7922    0.6399
                    0.3642    0.7277    0.6430
                    0.3214    0.6597    0.6383
                    0.2947    0.5918    0.6264
                    0.2722    0.5253    0.6113
                    0.2528    0.4593    0.5967
                    0.2421    0.3916    0.5830]);

                for ie = 1:length(observer_num)
                    this_col = observer_num(ie)+1;
                    if this_col > 10
                        this_col = 10;
                    end
                    l_col = uistyle("BackgroundColor",cmap_obs(this_col,:));
                    addStyle(userTable3,l_col,"cell",[ie,1])
                end
            end
            lCol_t = uistyle("FontColor",[0, 102, 204]./256);
            addStyle(userTable3,lCol_t,"column",3)
            pause(0.01)
            set(lblLoadingDir,'Visible','off')
            userTable3.Selection = [];
            set(userTable3,'Visible','on')
        end
    end

lblGracious = [];

% Function for submitting data menu
    function submitData(src,event)

        set(UserFig,'Color','w')
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')

            rng('shuffle')
            rand_vidCT = round(rand(1)*(n_loading_vidsCT-1))+1;
            dispVidCT = coralLoadingMovie(UserFig,resourceRoot,'submit',rand_vidCT,figscale);

            lblGracious = coralUi(@uicontrol,min(1,figscale),13,UserFig,'Style','text','String',{'CoralCache depends on your data!';'Thank you for sharing your data for this community effort.'},...
                'Position',[figscale*100,figscale*680,500,figscale*45],'Units','normalized','FontSize',fsize1-2+fsizeAdd,'FontName','Fanta','Visible','on',...
                'BackgroundColor','w');

        end

        set(mainMenuIn,'Visible','on')
        set(sendDataIn,'Visible','on')
        set(editDataIn,'Visible','on')
        set(sendDataFileIn,'Visible','on')
        set(sendXrayIn,'Visible','on')
        set(getMetaDataIn,'Visible','on')
        set(sendMetaDataIn,'Visible','on')
        set(sendVideoIn,'Visible','on')
        set(lblOverwrite,'Visible','off')
        set(lblUploadError,'Visible','off')
        set(lblUploadError2,'Visible','off')
        set(directSubmit0In,'Visible','on') %ZZ turn back on for direct submission

        % Turn visibility off for all the core-selection drop-down menus
        set(startIn,'Visible','off')
        set(htextLocked,'Visible','off')
        set(regionIn,'Visible','off')
        set(subRegionIn,'Visible','off')
        set(coreIn,'Visible','off')
        set(UserSetIn,'Visible','off')
        set(startIn,'Visible','off')
        set(previewIn,'Visible','off')
        set(htextUser,'Visible','off')
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            set(userProfileIn,'Visible','off')
            set(coreDirIn,'Visible','off')
        end
        set(htextSave,'Visible','off')
        set(saveDataIn,'Visible','off')
        try
            set(sectionIn,'Visible','off')
        catch
        end
        set(openLastIn,'Visible','off')
        set(htextsubRegion,'Visible','off')
        set(htextCore,'Visible','off')
        set(htextSection,'Visible','off')
        set(htextRegion,'Visible','off')
        set(coreIn,'Visible','off')
        set(openChooseIn, 'Visible','off')
        set(fileSizePreview,'Visible','off')
        set(dataModeLabel,'Visible','off');
        set(getDataIn,'Visible','off')
        set(SubmitDataIn,'Visible','off')
        set(calibCurveIn,'Visible','off')
        set(uiAbout3,'Visible','on')
        set(uiAboutCancel3,'Visible','off')
        %uistack(uiAbout3,'top')
        set(htextLink4,'Visible','on')

        set(h_map_cover,'Visible','on','Color','w','xcolor','w','ycolor','w');
        patch(h_map_cover,[0,1],[0,1],[1 1 1],'EdgeColor','none')

    end

editDataIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Modify data'},'Visible','off',...
    'Position',figscale*[715,170,250,50],'Units','normalized','BackgroundColor',[1.0, 0.78, 0.27],'FontSize',fsize1,'FontName','Arial','Callback',@editData);

editDataCancelIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Go back'},'Visible','off',...
    'Position',figscale*[715,120,250,50],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'FontSize',fsize1,'FontName','Arial','Callback',@editDataCancel);

directSubmit0In = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Direct submission & editing'},'Visible','off',...
    'Position',figscale*[715,90,250,50],'Units','normalized','BackgroundColor',[255, 224, 153]./255,'FontSize',fsize1,'FontName','Arial','Callback',@directSubmit0);

directSubmitIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Yes, I read about this';'in the user guide.'},'Visible','off',...
    'Position',figscale*[715,340,250,50],'Units','normalized','BackgroundColor',[255, 199, 69]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@directSubmit);

htextLinkUserGuide = coralUi(@uihyperlink,figscale,14,UserFig,'URL','https://www.reeflab.science/uploads/1/3/0/8/130817513/coralct-userguide-3-1-3.pdf','Text','Go to user guide',...
        'FontSize',fsize1,'FontName','Arial','Visible','off','Position',figscale*[715,280,250,30]);

directSubmitGoIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Submit!'},'Visible','off','Enable','off',...
    'Position',figscale*[715,280,250,50],'Units','normalized','BackgroundColor',[117, 209, 237]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@directSubmitGo);

directSubmitMetaIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Select completed metadata';'template file'},'Visible','off',...
    'Position',figscale*[715,360,250,50],'Units','normalized','BackgroundColor',[38, 171, 209]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@directSubmitMeta);

directEditMetaIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Select metadata file:';'update existing core info'},'Visible','off',...
    'Position',figscale*[715,520,250,50],'Units','normalized','BackgroundColor',[0.0, 0.59, 0.76],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@directEditMeta);

directEditCiteIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'View/edit core';'citation info'},'Visible','off',...
    'Position',figscale*[715,600,250,50],'Units','normalized','BackgroundColor',[0.0, 0.59, 0.76],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@checkCite);

directSubmitDataIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Select CT scan or X-ray'},'Visible','off',...
    'Position',figscale*[715,440,250,50],'Units','normalized','BackgroundColor',[38, 171, 209]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@directSubmitData);

makeMapIn0 = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Make a map'},'Visible','off',...
    'Position',figscale*[715,200,250,50],'Units','normalized','BackgroundColor',[255, 224, 153]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@makeMap0);

makeMapIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Send request'},'Visible','off',...
    'Position',figscale*[715,280,250,50],'Units','normalized','BackgroundColor',[255, 224, 153]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@makeMap);

mapCancelIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Go back'},'Visible','off',...
    'Position',figscale*[715,120,250,50],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'FontSize',fsize1,'FontName','Arial','Callback',@mapCancel);

sendDataIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Submit data folder'},'Visible','off',...
    'Position',figscale*[715,570,250,50],'Units','normalized','BackgroundColor',[0.15, 0.67, 0.82],'FontSize',fsize1,'FontName','Arial','Callback',@sendDataFolder);

sendDataFileIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Submit zipped file'},'Visible','off',...
    'Position',figscale*[715,650,250,50],'Units','normalized','BackgroundColor',[0.0, 0.59, 0.76],'FontSize',fsize1,'FontName','Arial','Callback',@sendDataFile);

getMetaDataIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Get metadata template'},'Visible','off',...
    'Position',figscale*[715,330,250,50],'Units','normalized','BackgroundColor',[0.96, 0.39, 0.16],'FontSize',fsize1,'FontName','Arial','Callback',@getMetaDataTemplate);

sendXrayIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Submit X-ray image file'},'Visible','off',...
    'Position',figscale*[715,490,250,50],'Units','normalized','BackgroundColor',[0.31, 0.74, 0.87],'FontSize',fsize1,'FontName','Arial','Callback',@sendXrayFile);

sendMetaDataIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Submit metadata file'},'Visible','off',...
    'Position',figscale*[715,410,250,50],'Units','normalized','BackgroundColor',[0.46, 0.82, 0.93],'FontSize',fsize1,'FontName','Arial','Callback',@sendMetaDataFile);

sendVideoIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Submit a fieldwork video';'for loading screens'},'Visible','off',...
    'Position',figscale*[715,250,250,50],'Units','normalized','BackgroundColor',[0.99, 0.54, 0.19],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@sendVideoFile);

lblThanksCT = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Thank you for sending your CT data!','Position',figscale*[690,30,300,25],...
    'BackgroundColor','none','FontSize',fsize1-4,'FontName','Arial','Units','normalized','Visible','off');

lblThanksMeta = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Thank you for sending your metadata!','Position',figscale*[690,30,300,25],...
    'BackgroundColor','none','FontSize',fsize1-4,'FontName','Arial','Units','normalized','Visible','off');

lblOverwrite = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String',{'This would overwrite an existing file or folder.';'Please rename your file/folder or contact Support'},'Position',figscale*[690,5,300,60],...
    'BackgroundColor','none','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Units','normalized','Visible','off');

lblUploadError = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',{'Error uploading folder!';'Try again, or convert to a zipped file'},'Position',figscale*[690,5,300,60],...
    'BackgroundColor','none','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Units','normalized','Visible','off');

lblUploadError2 = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',{'Error uploading file!';'Try again, or contact Support'},'Position',figscale*[690,5,300,60],...
    'BackgroundColor','none','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Units','normalized','Visible','off');

convertTifIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
    'String',coralModernLayout({'Convert Tifs: choose a folder containing .tif files'},{'Convert Tifs: choose a folder';'containing .tif files'}),'Visible','off',...
    'Position',figscale*[715,600,300,60],'Units','normalized','BackgroundColor',[245, 100, 41]./255,'FontSize',fsize1-4,'FontName','Arial','Callback',@convertTif);

resizeDicomsIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
    'String',coralModernLayout({'Resize DICOMS: choose a folder containing a';'subfolder with .dcm files'},{'Resize DICOMS: choose a folder';'containing a subfolder with .dcm files'}),'Visible','off',...
    'Position',figscale*[715,480,300,60],'Units','normalized','BackgroundColor',[253, 138, 49]./255,'FontSize',fsize1-4,'FontName','Arial','Callback',@resizeDicoms);

rotateDicomsIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
    'String',coralModernLayout({'Rotate DICOMS: choose a folder containing a';'subfolder with .dcm files'},{'Rotate DICOMS: choose a folder';'containing a subfolder with .dcm files'}),'Visible','off',...
    'Position',figscale*[715,360,300,60],'Units','normalized','BackgroundColor',[255, 199, 69]./255,'FontSize',fsize1-4,'FontName','Arial','Callback',@rotateDicoms);

cropDicomsIn0 = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
    'String',coralModernLayout({'Crop DICOMS: choose a folder containing a';'subfolder with .dcm files'},{'Crop DICOMS: choose a folder';'containing a subfolder with .dcm files'}),'Visible','off',...
    'Position',figscale*[715,240,300,60],'Units','normalized','BackgroundColor',[255, 224, 153]./255,'FontSize',fsize1-4,'FontName','Arial','Callback',@cropDicoms0);

cropDicomsInAxial = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
    'String',{'Crop from axial view'},'Visible','off',...
    'Position',figscale*[715,480,300,60],'Units','normalized','BackgroundColor',[255, 224, 153]./255,'FontSize',fsize1-4,'FontName','Arial','Callback',@cropDicomsAxial);

cropDicomsInSagittal = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
    'String',{'Crop from sagittal view'},'Visible','off',...
    'Position',figscale*[715,360,300,60],'Units','normalized','BackgroundColor',[255, 224, 153]./255,'FontSize',fsize1-4,'FontName','Arial','Callback',@cropDicomsSagittal);

cropDicomsInCoronal = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
    'String',{'Crop from coronal view'},'Visible','off',...
    'Position',figscale*[715,240,300,60],'Units','normalized','BackgroundColor',[255, 224, 153]./255,'FontSize',fsize1-4,'FontName','Arial','Callback',@cropDicomsCoronal);

uiAbout3 = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton',...
    'String',{'Help'},'Visible','off',...
    'Position',figscale*[225,10,150,25],'Units','normalized','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@about3_callback);

uiAboutCancel3 = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton',...
    'String',{'Done with help'},'Visible','off',...
    'Position',figscale*[225,10,150,25],'Units','normalized','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@about3Cancel_callback);

htextLink4 = coralUi(@uihyperlink,figscale,12,UserFig,'URL','https://www.reeflab.science/coralct.html','Text','www.coralct.org',...
        'FontSize',fsize1,'FontName','Arial','Visible','off','Position',figscale*[575,10,120,25]);

htextAbout3 = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String',' ',...
    'Position',figscale*[50,200,400,400],'Units','normalized','FontSize',fsize1-4,'FontName','Arial','Visible','off','BackgroundColor','w');

selpath4 = [];
function cropDicoms0(src,event)
    set(UserFig,'Visible','off')
    pause(0.001)
    selpath4 = uigetdir;
    set(UserFig,'Visible','on')
    if isequal(selpath4,0), return, end

    set(resizeDicomsIn,'Visible','off')
    set(rotateDicomsIn,'Visible','off')
    set(convertTifIn,'Visible','off')
    set(cropDicomsIn0,'Visible','off')
    set(cropDicomsInAxial,'Visible','on')
    set(cropDicomsInSagittal,'Visible','on')
    set(cropDicomsInCoronal,'Visible','on')

end

    function cropDicomsAxial(~,~)
        runCoralCrop('axial')
    end
    function cropDicomsSagittal(~,~)
        runCoralCrop('sagittal')
    end
    function cropDicomsCoronal(~,~)
        runCoralCrop('coronal')
    end
    function runCoralCrop(cropMode)
        if runCoralPrep(selpath4,cropMode,[]) && isgraphics(UserFig)
            editDataCancel
        end
    end

    function complete = runCoralPrep(inputFolder,prepMode,parameters)
        complete = false;
        enabledBefore = findall(UserFig,'Type','uicontrol','Visible','on','Enable','on');
        lastPercent = -1;
        prog = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton', ...
            'String','Preparing... Cancel','Position',figscale*[715 40 250 52], ...
            'Units','normalized','FontSize',fsize1-2,'FontName','Arial', ...
            'Callback',@(source,~)set(source,'UserData',true),'UserData',false);
        prepGuard = onCleanup(@()coralRestorePrep(prog,enabledBefore));
        set(enabledBefore,'Enable','off')
        try
            newSeries = coralPrepare(inputFolder,prepMode,parameters,@updatePreparation,figscale);
            if ~isempty(newSeries) && isgraphics(UserFig)
                complete = true;
                fprintf('Saved DICOM series in %s\n',newSeries)
                if strcmp(UserFig.Visible,'on')
                    uialert(UserFig,['Saved the complete series in ' newSeries], ...
                        'DICOM preparation','Icon','success')
                end
            end
        catch prepError
            if isgraphics(UserFig) && ~strcmp(prepError.identifier,'CoralCT:PrepCanceled')
                if strcmp(UserFig.Visible,'off'), rethrow(prepError), end
                uialert(UserFig,prepError.message,'DICOM preparation stopped')
            end
        end
        function updatePreparation(part)
            if ~isgraphics(UserFig) || ~isgraphics(prog) || prog.UserData
                error('CoralCT:PrepCanceled','Preparation canceled.')
            end
            percent = min(100,max(0,round(100*part)));
            if percent~=lastPercent
                set(prog,'String',sprintf('Preparing %d%%   Cancel',percent))
                lastPercent = percent;
            end
            drawnow limitrate
            if ~isgraphics(UserFig) || ~isgraphics(prog) || prog.UserData
                error('CoralCT:PrepCanceled','Preparation canceled.')
            end
        end
    end

    function about3_callback(src,event)

        set(htextAbout3,'String',' ')
        about_text_label = sprintf(['Use the buttons to the right to submit data to the CoralCache server. Please ' ...
            'try to use the direct submission when possible - there are instructions for this in the user guide ' ...
            'and tutorial videos at https://www.reeflab.science/tutorials.html. If using the other buttons, after '  ...
            'submitting, there will be a delay before your submission is available on CoralCT because we need to work through your data.' ...
            '\n\nIf submitting CT scans, these should be in DICOM format (.dcm or .dicom). Preferably, compress all of the DICOMS ' ...
            'for one core into a .zip file, name the file CORENAME.zip where CORENAME is your sample name for that core, and ' ...
            'use the ''Submit zipped file'' button. If you need to convert TIFF images into DICOMS, use the ''Modify data'' button before compressing.' ...
            '\n\nSome CT scans may benefit from resizing. If the compressed file is greater than 500MB, you may experience some lagging ' ...
            'while clicking on bands. Visit www.coralct.org for additional guidance and example videos of the effects of resizing.' ...
            '\n\nYou may also upload DICOMS by selecting the folder containing the DICOM images and using the ''Submit data folder'' button. ' ...
            'However, this is not preferred because it will take much longer to upload.' ...
            '\n\nX-ray images can be submitted either by pressing the ''Submit X-ray image file'' button (for TIFF, JPG, or PNG), or by placing image ' ...
            'files in a folder and submitting the folder with the ''Submit data folder button''.' ...
            '\n\nAll submissions should include a metadata file submission, preferrably using our template. You can add multiple rows in one metadata ' ...
            'file if submitting multiple cores. Visit www.coralct.org for more guidance on the metadata template.' ...
            '\n\nWe also encourage submitting fieldwork or coral reef videos so we can add variety to the loading screens!']);

        set(htextAbout3,'String',about_text_label,'Visible','on','Units','pixels',...
            'Position',figscale*[50,120,580,530],'Units','normalized','HorizontalAlignment', 'left','FontSize',coralWinSize(fsize1-3+fsizeAdd,12,figscale))
        pause(0.01)

        set(dispVidCT,'Visible','off')

        set(uiAboutCancel3,'Visible','on')
        set(uiAbout3,'Visible','off')

    end

    function about3Cancel_callback(src,event)

        set(dispVidCT,'Visible','on')

        set(uiAboutCancel3,'Visible','off')
        set(htextAbout3,'Visible','off')
        set(uiAbout3,'Visible','on')

    end

    function makeMap0(src,event)
        if ~sampleMapRequests
            uialert(UserFig,'The sample server does not currently accept map requests.', ...
                'Public sample collection','Icon','info');
            return
        end
        set(makeMapIn,'Visible','on')
        set(htextLatN,'Visible','on')
        set(latNsetIn,'Visible','on')
        set(htextLatS,'Visible','on')
        set(latSsetIn,'Visible','on')
        set(htextLonE,'Visible','on')
        set(lonEsetIn,'Visible','on')
        set(htextLonW,'Visible','on')
        set(lonWsetIn,'Visible','on')
        set(htextMapName,'Visible','on')
        set(mapNameSetIn,'Visible','on')
        set(directSubmitGoIn,'Visible','off')
        set(directSubmitMetaIn,'Visible','off')
        set(directSubmitDataIn,'Visible','off')
        set(directEditMetaIn,'Visible','off')
        set(directEditCiteIn,'Visible','off')
        set(directSubmitIn,'Visible','off')
        set(htextLinkUserGuide,'Visible','off')
        set(makeMapIn0,'Visible','off')
        set(mapCancelIn,'Visible','on')
        set(mapResIn,'Visible','on')
        set(htextMapRes,'Visible','on')
        set(editDataCancelIn,'Visible','off')
        
    end

    function mapCancel(src,event)
        set(makeMapIn,'Visible','off')
        set(htextLatN,'Visible','off')
        set(latNsetIn,'Visible','off')
        set(htextLatS,'Visible','off')
        set(latSsetIn,'Visible','off')
        set(htextLonE,'Visible','off')
        set(lonEsetIn,'Visible','off')
        set(htextLonW,'Visible','off')
        set(lonWsetIn,'Visible','off')
        set(htextMapName,'Visible','off')
        set(mapNameSetIn,'Visible','off')
        set(directSubmitGoIn,'Visible','on')
        set(directSubmitMetaIn,'Visible','on')
        set(directSubmitDataIn,'Visible','on')
        set(directEditMetaIn,'Visible','on')
        set(directEditCiteIn,'Visible','on')
        set(makeMapIn0,'Visible','on')
        set(mapCancelIn,'Visible','off')
        set(mapResIn,'Visible','off')
        set(htextMapRes,'Visible','off')
        set(editDataCancelIn,'Visible','on')
        set(coordSetError,'Visible','off')
    end

htextMapRes = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Map resolution:','Visible','off',...
    'Position',figscale*[760,525,150,24],'Units','normalized','BackgroundColor','none','ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial');

mapResIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','popupmenu',...
    'Position',figscale*[760,500,150,25],'Units','normalized',...
    'String',{'Highest','High','Intermediate','Low','Lowest'},'Visible','off',...
    'Callback',@mapRes);

mapResSave = {'Highest'};
mapResOptions = {'Highest','High','Intermediate','Low','Lowest'};
    function mapRes(src,event)
        mapResSave = mapResOptions(mapResIn.Value);
    end

coordSetError = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String',' ','Visible','off',...
    'Position',figscale*[760,680,150,40],'Units','normalized','BackgroundColor','none','ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial');


htextLonW = coralUi(@uicontrol,figscale,[12 715 625 23 20],UserFig,'Style','text','String','W:','Visible','off',...
    'Position',figscale*[720,625,15,20],'Units','normalized','BackgroundColor','none','ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial');

lonWsetIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Visible','off',...
    'Position',figscale*[740,625,60,20],'Units','normalized','Callback', @makeMapWset);

mapWset = [];
    function makeMapWset(src,event)
        mapWset = str2num(lonWsetIn.String);
        set(coordSetError,'Visible','off')
        if length(mapWset) == 0
            set(coordSetError,'String','Enter only numbers','Visible','on')
        end
        try
            if mapWset >= -180 && mapWset <= 180
            else
                set(coordSetError,'String',{'Longitude must be';'within -180 to 180'},'Visible','on')
            end
        catch
        end
    end

htextLatN = coralUi(@uicontrol,figscale,[12 795 650 23 20],UserFig,'Style','text','String','N:','Visible','off',...
    'Position',figscale*[800,650,15,20],'Units','normalized','BackgroundColor','none','ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial');

latNsetIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Visible','off',...
    'Position',figscale*[820,650,60,20],'Units','normalized','Callback', @makeMapNset);

mapNset = [];
    function makeMapNset(src,event)
        mapNset = str2num(latNsetIn.String);
        set(coordSetError,'Visible','off')
        if length(mapNset) == 0
            set(coordSetError,'String','Enter only numbers','Visible','on')
        end
        try
            if mapNset >= -90 && mapNset <= 90
            else
                set(coordSetError,'String',{'Latitude must be';'within -90 to 90'},'Visible','on')
            end
        catch
        end
    end

htextLatS = coralUi(@uicontrol,figscale,[12 795 600 23 20],UserFig,'Style','text','String','S:','Visible','off',...
    'Position',figscale*[800,600,15,20],'Units','normalized','BackgroundColor','none','ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial');

latSsetIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Visible','off',...
    'Position',figscale*[820,600,60,20],'Units','normalized','Callback', @makeMapSset);

mapSset = [];
    function makeMapSset(src,event)
        mapSset = str2num(latSsetIn.String);
        set(coordSetError,'Visible','off')
        if length(mapSset) == 0
            set(coordSetError,'String','Enter only numbers','Visible','on')
        end
        try
            if mapSset >= -90 && mapSset <= 90
            else
                set(coordSetError,'String',{'Latitude must be';'within -90 to 90'},'Visible','on')
            end
        catch
        end
    end

htextLonE = coralUi(@uicontrol,figscale,[12 875 625 23 20],UserFig,'Style','text','String','E:','Visible','off',...
    'Position',figscale*[880,625,15,20],'Units','normalized','BackgroundColor','none','ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial');

lonEsetIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Visible','off',...
    'Position',figscale*[900,625,60,20],'Units','normalized','Callback', @makeMapEset);

mapEset = [];
    function makeMapEset(src,event)
        mapEset = str2num(lonEsetIn.String);
        set(coordSetError,'Visible','off')
        if length(mapEset) == 0
            set(coordSetError,'String','Enter only numbers','Visible','on')
        end
        try
            if mapEset >= -180 && mapEset <= 180
            else
                set(coordSetError,'String',{'Longitude must be';'within -180 to 180'},'Visible','on')
            end
        catch
        end
    end

htextMapName = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','Region or subregion name:','Visible','off',...
    'Position',figscale*[735,445,200,20],'Units','normalized','BackgroundColor','none','ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial');

mapNameSetIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Visible','off',...
    'Position',figscale*[735,420,200,20],'Units','normalized','Callback', @mapNameSet);

mapName = ' ';
    function mapNameSet(src,event)
        mapName = mapNameSetIn.String;
    end

    function makeMap(src,event)

        set(makeMapIn,'Enable','off')

        try

            if max(strcmp(mapResSave,mapResOptions))<1
                set(coordSetError,'String',{'Please choose a resolution'},'Visible','on')
                set(makeMapIn,'Enable','on')
            elseif mapWset < -180 || mapWset > 180 || mapEset < -180 || mapEset > 180
                set(coordSetError,'String',{'Longitude must be';'within -180 to 180'},'Visible','on')
                set(makeMapIn,'Enable','on')
            elseif mapNset < -90 || mapNset > 90 || mapSset < -90 || mapSset > 90
                set(coordSetError,'String',{'Latitude must be';'within -90 to 90'},'Visible','on')
                set(makeMapIn,'Enable','on')
            elseif mapNset <= mapSset
                set(coordSetError,'String',{'N value must be';'greater than S value'},'Visible','on')
                set(makeMapIn,'Enable','on')
            elseif mapEset <= mapWset
                set(coordSetError,'String',{'E value must be';'greater than W value'},'Visible','on')
                set(makeMapIn,'Enable','on')
            else
                set(coordSetError,'Visible','off')
                C = {mapResSave{1}, string(num2str(mapNset)), string(num2str(mapSset)), string(num2str(mapEset)), string(num2str(mapWset)), mapName, saveFileName};
                fid = fopen(fullfile(refPath,strcat('map_request_',num2str(mapNset), num2str(mapSset), num2str(mapEset), num2str(mapWset),'.csv')));
                writecell(C,fullfile(refPath,strcat('map_request_',num2str(mapNset), num2str(mapSset), num2str(mapEset), num2str(mapWset),'.csv')));
                try fclose(fid);
                catch
                end

                % connect
                try
                    cache3 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
                    cd(cache3,'coralct/CoralCache/submitted_maps')
                    mput(cache3,fullfile(refPath,strcat('map_request_',num2str(mapNset), num2str(mapSset), num2str(mapEset), num2str(mapWset),'.csv')))
                    delete(fullfile(refPath,strcat('map_request_',num2str(mapNset), num2str(mapSset), num2str(mapEset), num2str(mapWset),'.csv')))
                    close(cache3)
                catch
                    try
                    connectTimes = [1 3]/60; % seconds expressed in minutes
                        connectionEstablished = 0;
                        for ij = 1:length(connectTimes)
                            if connectionEstablished == 0
                                if round(60*connectTimes(ij)) == 1
                                    waitText = [' ',num2str(round(60*connectTimes(ij))),' second.']
                                else
                                    waitText = [' ',num2str(round(60*connectTimes(ij))),' seconds.']
                                end
                                set(lblSendingDirect,'Units','Pixels','Visible','on',...
                                    'String',{'Error connecting to server.';strcat('Trying again in',waitText)})
                                pause(connectTimes(ij)*60)
                                try
                                    cache3 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
                                    cd(cache3,'coralct/CoralCache/submitted_maps')
                                    mput(cache3,fullfile(refPath,strcat('map_request_',num2str(mapNset), num2str(mapSset), num2str(mapEset), num2str(mapWset),'.csv')))
                                    delete(fullfile(refPath,strcat('map_request_',num2str(mapNset), num2str(mapSset), num2str(mapEset), num2str(mapWset),'.csv')))
                                    close(cache3)
                                    connectionEstablished = 1;
                                    set(lblSendingDirect,'String','Sending data...')
                                catch
                                end
                            end
                        end
                        if connectionEstablished == 0
                            zz = abjfl; % if we made it through end of loop, cause an error to display error code below
                        end
                    catch
                        set(lblSendingDirect,'Visible','on',...
                            'String',{'Error connecting to server. (code 040)';'Please try again later.'})
                     uialert(UserFig,'CoralCache is unavailable. Please try again.','CoralCT');return
                    end
                end
                set(coordSetError,'String',{'Submission successful'},'Visible','on')
                set(lonEsetIn,'String','')
                set(lonWsetIn,'String','')
                set(latNsetIn,'String','')
                set(latSsetIn,'String','')
                set(mapNameSetIn,'String','')
                set(makeMapIn,'Enable','on')
                %pause(10)
                try set(coordSetError,'Visible','off')
                catch
                end
            end

        catch
            set(coordSetError,'String',{'Request unsuccessful';'please try again'},'Visible','on')
            set(makeMapIn,'Enable','on')
        end

    end


    function directSubmit0(src,event)

        set(sendDataIn,'Visible','off')
        set(editDataIn,'Visible','off')
        set(sendDataFileIn,'Visible','off')
        set(sendXrayIn,'Visible','off')
        set(getMetaDataIn,'Visible','off')
        set(sendMetaDataIn,'Visible','off')
        set(sendVideoIn,'Visible','off')
        set(mainMenuIn,'Visible','off')
        set(lblThanksCT,'Visible','off')
        set(lblGotMeta,'Visible','off')
        set(lblThanksMeta,'Visible','off')
        set(lblOverwrite,'Visible','off')
        set(lblUploadError,'Visible','off')
        set(lblUploadError2,'Visible','off')

        set(editDataCancelIn,'Visible','on')
        set(directSubmitIn,'Visible','on')
        set(htextLinkUserGuide,'Visible','on')
        set(directSubmit0In,'Visible','off')

    end

    function directSubmit(src,event)

        set(directSubmitIn,'Visible','off')
        set(htextLinkUserGuide,'Visible','off')
        set(directSubmitGoIn,'Visible','on')
        set(directSubmitDataIn,'Visible','on')
        set(directSubmitMetaIn,'Visible','on')
        set(directEditMetaIn,'Visible','on')
        set(directEditCiteIn,'Visible','on')

        set(makeMapIn0,'Visible','on')
        editingMetaRow = 0;
        haveMeta = 0;
        haveData = 0;

    end

datafile2send = [];
metafile2send = [];
selpathmeta = [];
selpathdata = [];
haveMeta = 0;
haveData = 0;

    function directSubmitMeta(src,event)

        set(UserFig,'Visible','off')
        pause(0.001)

        [metafile2send,selpathmeta] = uigetfile({'*.xlsx'},'Choose metadata');
        set(UserFig,'Visible','on')
        if isequal(metafile2send,0), return, end

        set(directSubmitMetaIn,'Enable','off')
        set(directEditMetaIn,'Enable','off')
        set(directEditCiteIn,'Enable','off')
        set(makeMapIn0,'Enable','off')
        haveMeta = 1;
        if haveData == 1
            set(directSubmitGoIn,'Enable','on')
        end

    end

    editCiteCancelIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Go back'},'Visible','off',...
    'Position',figscale*[665,120,250,50],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'FontSize',fsize1,'FontName','Arial','Callback',@editCiteCancel);

    function editCiteCancel(src,event)

        set(editDataCancelIn,'Visible','on')
        set(directSubmitMetaIn,'Visible','on')
        set(directSubmitDataIn,'Visible','on')
        set(directEditMetaIn,'Visible','on')
        set(directEditCiteIn,'Visible','on')
        set(directSubmitGoIn,'Visible','on')
        set(uiAbout3,'Enable','on')
        set(makeMapIn0,'Visible','on')

        set(editCiteCancelIn,'Visible','off')
        set(lblCiteDOI,'Visible','off')
        set(lblCiteDOIEdit,'Visible','off')
        set(lblCiteTitle,'Visible','off')
        set(lblCiteTitleEdit,'Visible','off')
        set(lblCiteAuthor,'Visible','off')
        set(lblCiteAuthorEdit,'Visible','off')
        set(lblCiteJournal,'Visible','off')
        set(lblCiteJournalEdit,'Visible','off')
        set(lblCiteVolume,'Visible','off')
        set(lblCiteVolumeEdit,'Visible','off')
        set(lblCiteNumber,'Visible','off')
        set(lblCiteNumberEdit,'Visible','off')
        set(lblCitePage,'Visible','off')
        set(lblCitePageEdit,'Visible','off')
        set(lblCiteYear,'Visible','off')
        set(lblCiteYearEdit,'Visible','off')
        set(lblCoreCite,'Visible','off')
        set(coreCiteIn,'Visible','off')
        set(coreCiteSearchIn,'Visible','off')
        set(lblCoreSearchStatus,'Visible','off')
        set(coreCiteApplyIn,'Visible','off')
        set(makeLiPDIn2,'Visible','off')
        set(coreCiteSearchByDOIIn,'Visible','off')
        set(coreCiteApplyListIn,'Visible','off')
        set(lblCoreCiteAdd,'Visible','off')
        set(coreCiteAddIn,'Visible','off')
        set(coreCiteAddApplyIn,'Visible','off')
        set(lblCoreAddStatus,'Visible','off')

    end

    lblCiteDOI = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','doi:','Position',figscale*[490,550,100,20],...
    'BackgroundColor','none','HorizontalAlignment','right','FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCiteDOIEdit = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Position',figscale*[600,550,380,20],...
    'FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCiteTitle = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','title:','Position',figscale*[490,525,100,20],...
    'BackgroundColor','none','HorizontalAlignment','right','FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCiteTitleEdit = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Position',figscale*[600,525,380,20],...
    'FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCiteAuthor = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','author(s):','Position',figscale*[490,500,100,20],...
    'BackgroundColor','none','HorizontalAlignment','right','FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCiteAuthorEdit = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Position',figscale*[600,500,380,20],...
    'FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCiteJournal = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','journal:','Position',figscale*[490,475,100,20],...
    'BackgroundColor','none','HorizontalAlignment','right','FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCiteJournalEdit = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Position',figscale*[600,475,380,20],...
    'FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');
    
    lblCiteVolume = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','volume:','Position',figscale*[490,450,100,20],...
    'BackgroundColor','none','HorizontalAlignment','right','FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');
    
    lblCiteVolumeEdit = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Position',figscale*[600,450,380,20],...
    'FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCiteNumber = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','number:','Position',figscale*[490,425,100,20],...
    'BackgroundColor','none','HorizontalAlignment','right','FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');
    
    lblCiteNumberEdit = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Position',figscale*[600,425,380,20],...
    'FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCitePage = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','pages:','Position',figscale*[490,400,100,20],...
    'BackgroundColor','none','HorizontalAlignment','right','FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCitePageEdit = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Position',figscale*[600,400,380,20],...
    'FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCiteYear = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','year:','Position',figscale*[490,375,100,20],...
    'BackgroundColor','none','HorizontalAlignment','right','FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCiteYearEdit = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Position',figscale*[600,375,380,20],...
    'FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    lblCoreCite = coralUi(@uicontrol,figscale,[12 690 648 200 23],UserFig,'Style','text','String','Enter core name:','Position',figscale*[690,640,200,25],...
    'BackgroundColor','none','FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    coreCiteIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Visible','off','String','',...
    'Position',figscale*[690,625,200,20],'Units','normalized');

    coreCiteSearchIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
        'String',{'Search'},'Visible','off',...
        'Position',figscale*[755,600,70,20],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@coreCiteSearch);

    coreCiteSearchByDOIIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
        'String',{'Search doi'},'Visible','off',...
        'Position',figscale*[990,550,80,20],'Units','normalized','BackgroundColor',[0.88,0.9,0.54],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@coreCiteSearchByDOI);

    lblCoreSearchStatus = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','','Position',figscale*[640,577,300,20],...
    'BackgroundColor','none','FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');

    coreCiteApplyIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
        'String',{'Add BibTex to core directory'},'Visible','off',...
        'Position',figscale*[690,200,200,20],'Units','normalized','BackgroundColor',[38, 171, 209]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@coreCiteApply);

    makeLiPDIn2 = coralUi(@uicheckbox,figscale,12,UserFig,'Text','Create LiPD file(s)',...
                'Value',0,'Position',figscale*[690,175,200,25],'Visible','off',...
                'FontSize',fsize1,'FontName','Arial','FontColor','k');

    coreCiteApplyListIn = coralUi(@uilistbox,figscale,12,UserFig,'Items',{''},'Visible','off',...
            'Position',figscale*[830,235,150,125],'FontName','Arial');

    lblCoreCiteAdd = coralUi(@uicontrol,figscale,[12 600 335 124 25],UserFig,'Style','text','String','Apply to cores:','Position',figscale*[600,335,100,25],...
    'BackgroundColor','none','FontSize',figscale*10,'FontName','Arial','Units','normalized','HorizontalAlignment','left','Visible','off');

    coreCiteAddIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','Visible','off','String','',...
    'Position',figscale*[600,305,200,20],'Units','normalized');

    coreCiteAddApplyIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
        'String',{'Add/remove core'},'Visible','off',...
        'Position',figscale*[600,275,140,25],'Units','normalized','BackgroundColor',[38, 171, 209]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@addCoreCiteTable);

    lblCoreAddStatus = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','','Position',figscale*[600,235,200,40],...
    'BackgroundColor','none','FontSize',figscale*10,'FontName','Arial','Units','normalized','Visible','off');
    
    citeList = {''};
    function addCoreCiteTable(src,event)

        validCore = 0;
        try coreFound = find(strcmp(coralDir.textdata(:,1),coreCiteAddIn.String));
            if length(coreFound)
                validCore = 1;
                set(lblCoreAddStatus,'Visible','off');
            end
        catch
            set(lblCoreAddStatus,'String','Invalid core name','Visible','on');
        end

        if validCore == 1
            if length(citeList) == 1
                citeList{1} = coreCiteIn.String;
                citeList{2} = coreCiteAddIn.String;
            else
                if any(strcmp(citeList,coreCiteAddIn.String)) % remove from list
                    citeList{find(strcmp(citeList,coreCiteAddIn.String))} = [];
                else % add to list
                    citeList{length(citeList)+1} = coreCiteAddIn.String;
                end
            end
        end
        coreCiteAddIn.String = '';
        coreCiteApplyListIn.Items = citeList;

    end

    searchingByDOIinput = 0;
    function coreCiteSearchByDOI(src,event)
        searchingByDOIinput = 1;
        coreCiteSearch
    end

    function coreCiteApply(src,event)

        % update bibtex variable
        bibTexStringNew = bibTexString;
        str1 = strsplit(bibTexStringNew,'title={');
        if length(str1)<2
            str3 = strcat(bibTexStringNew(1:end-1),', title={',lblCiteTitleEdit.String,'}}');
            bibTexStringNew = str3;
        else
            str2 = strsplit(str1{2},'}');
            if length(str2{1})
                str3 = strcat(extractBefore(bibTexStringNew,str2{1}),lblCiteTitleEdit.String,extractAfter(bibTexStringNew,str2{1}));
                bibTexStringNew = str3{1};
            end
        end
        str1 = strsplit(bibTexStringNew,'volume={');
        if length(str1)<2
            str3 = strcat(bibTexStringNew(1:end-1),', volume={',lblCiteVolumeEdit.String,'}}');
            bibTexStringNew = str3;
        else
            str2 = strsplit(str1{2},'}');
            if length(str2{1})
                str3 = strcat(extractBefore(bibTexStringNew,str2{1}),lblCiteVolumeEdit.String,extractAfter(bibTexStringNew,str2{1}));
                bibTexStringNew = str3{1};
            end
        end
        str1 = strsplit(bibTexStringNew,'DOI={');
        if length(str1)<2
            str3 = strcat(bibTexStringNew(1:end-1),', DOI={',lblCiteDOIEdit.String,'}}');
            bibTexStringNew = str3;
        else
            str2 = strsplit(str1{2},'}');
            if length(str2{1})
                str3 = strcat(extractBefore(bibTexStringNew,str2{1}),lblCiteDOIEdit.String,extractAfter(bibTexStringNew,str2{1}));
                bibTexStringNew = str3{1};
            end
        end
        str1 = strsplit(bibTexStringNew,'number={');
        if length(str1)<2
            str3 = strcat(bibTexStringNew(1:end-1),', number={',lblCiteNumberEdit.String,'}}');
            bibTexStringNew = str3;
        else
            str2 = strsplit(str1{2},'}');
            if length(str2{1})
                str3 = strcat(extractBefore(bibTexStringNew,str2{1}),lblCiteNumberEdit.String,extractAfter(bibTexStringNew,str2{1}));
                bibTexStringNew = str3{1};
            end
        end
        str1 = strsplit(bibTexStringNew,'journal={');
        if length(str1)<2
            str3 = strcat(bibTexStringNew(1:end-1),', journal={',lblCiteJournalEdit.String,'}}');
            bibTexStringNew = str3;
        else
            str2 = strsplit(str1{2},'}');
            if length(str2{1})
                str3 = strcat(extractBefore(bibTexStringNew,str2{1}),lblCiteJournalEdit.String,extractAfter(bibTexStringNew,str2{1}));
                bibTexStringNew = str3{1};
            end
        end
        str1 = strsplit(bibTexStringNew,'author={');
        if length(str1)<2
            str3 = strcat(bibTexStringNew(1:end-1),', author={',lblCiteAuthorEdit.String,'}}');
            bibTexStringNew = str3;
        else
            str2 = strsplit(str1{2},'}');
            if length(str2{1})
                str3 = strcat(extractBefore(bibTexStringNew,str2{1}),lblCiteAuthorEdit.String,extractAfter(bibTexStringNew,str2{1}));
                bibTexStringNew = str3{1};
            end
        end
        str1 = strsplit(bibTexStringNew,'year={');
        if length(str1)<2
            str3 = strcat(bibTexStringNew(1:end-1),', year={',lblCiteYearEdit.String,'}}');
            bibTexStringNew = str3;
        else
            str2 = strsplit(str1{2},'}');
            if length(str2{1})
                str3 = strcat(extractBefore(bibTexStringNew,str2{1}),lblCiteYearEdit.String,extractAfter(bibTexStringNew,str2{1}));
                bibTexStringNew = str3{1};
            end
        end
        str1 = strsplit(bibTexStringNew,'pages={');
        if length(str1)<2
            str3 = strcat(bibTexStringNew(1:end-1),', pages={',lblCitePageEdit.String,'}}');
            bibTexStringNew = str3;
        else
            str2 = strsplit(str1{2},'}');
            if length(str2{1})
                str3 = strcat(extractBefore(bibTexStringNew,str2{1}),lblCitePageEdit.String,extractAfter(bibTexStringNew,str2{1}));
                bibTexStringNew = str3{1};
            end
        end

        setappdata(UserFig,'CoralBusy',true)
        freeCiteBusy=onCleanup(@()coralFreeBusy(UserFig));
        try
            [citeNet,citeWork,citeBase,citeCatalog,citeRelease]=coralEditStart();
            assert(~isempty(citeList),'CoralCT:Cite','Select at least one core.')
            citeTargets=[];
            for iikk=1:numel(citeList)
                matching=find(strcmp(citeCatalog.textdata(2:end,1),citeList{iikk}))+1;
                assert(~isempty(matching),'CoralCT:Section','A selected core is missing.')
                for idxCite=matching(:)'
                    coralDirectoryRow(citeCatalog,citeList{iikk},citeCatalog.textdata{idxCite,2},true);
                    assert(coralOwner(citeCatalog,idxCite,saveFileName,admin),'CoralCT:Access','An owner must approve each section.')
                    if numel(doiUrl2)>1, citeCatalog.textdata{idxCite,8}=doiUrl2; end
                    if numel(bibTexStringNew)>1, citeCatalog.textdata{idxCite,10}=bibTexStringNew; end
                end
                citeTargets=union(citeTargets,matching);
            end
            coralCommitCatalog(citeNet,citeWork,citeBase,citeCatalog);
            coralDir=citeCatalog;
            citeFailures={};
            if makeLiPDIn2.Value
                for idxCite=citeTargets(:)'
                    try
                        coralExportLatest(citeCatalog,idxCite)
                    catch
                        citeFailures{end+1}=strjoin(citeCatalog.textdata(idxCite,1:2),'/');
                    end
                end
            end
            set(lblCoreSearchStatus,'Visible','on','String','Citations saved.')
            if ~isempty(citeFailures)
                uialert(UserFig,['Citations saved. LiPD export failed for ' strjoin(citeFailures,', ') '. Check the citation and your dated outputs.'],'LiPD')
            end
        catch reason
            set(lblCoreSearchStatus,'Visible','on','String',coralIssue(reason))
        end
    end

doiUrl2 = '';
bibTexString = '';
    function coreCiteSearch(src,event)

        doiUrl2 = '';
        bibTexString = '';
        coreInput = coreCiteIn.String;
        set(lblCiteTitleEdit,'String','')
        set(lblCiteAuthorEdit,'String','')
        set(lblCiteJournalEdit,'String','')
        set(lblCiteVolumeEdit,'String','')
        set(lblCiteNumberEdit,'String','')
        set(lblCitePageEdit,'String','')
        set(lblCiteYearEdit,'String','')
        bibtab = [];
        hasbib = 0;
        try coreFound = find(strcmp(coralDir.textdata(:,1),coreInput));
            if searchingByDOIinput == 0
                this_cite = coralDir.textdata{coreFound,8};
                set(lblCiteDOIEdit,'String','')
            end
            try
                if searchingByDOIinput == 1
                    if iscell(lblCiteDOIEdit.String)
                        this_cite = lblCiteDOIEdit.String{1};
                    else
                        this_cite = lblCiteDOIEdit.String;
                    end
                end
                if length(this_cite)<2
                    set(lblCoreSearchStatus,'Visible','on','String','No DOI found for this core')
                else
                    this_bib = coralDir.textdata{coreFound,10};
                    if length(this_bib)<3
                        doi = this_cite;
                        checkFront = strsplit(doi,'https://');
                        if length(checkFront)==2
                            doi = checkFront{2};
                        end
                        checkFront2 = strsplit(doi,'http://');
                        if length(checkFront2)==2
                            doi = checkFront2{2};
                        end
                        checkFront3 = strsplit(doi,'dx.doi.org/');
                        if length(checkFront3)==2
                            doi = checkFront3{2};
                        end
                        checkFront4 = strsplit(doi,'doi.org/');
                        if length(checkFront4)==2
                            doi = checkFront4{2};
                        end
                        % Construct the URL
                        doiUrl = ['https://dx.doi.org/', doi];
                        doiUrl2 = ['https://doi.org/', doi];

                        % Define the options to set the 'Accept' header for BibTeX format
                        options = weboptions('HeaderFields', {'Accept', 'text/bibliography; style=bibtex'});
                    else
                        hasbib = 1;
                    end

                    try
                        % Read the web content with the specified options
                        if length(this_bib)<3
                            bibtexEntry = webread(doiUrl, options);
                        else
                            bibtexEntry = this_bib;
                        end

                        % for directory file
                        bibTexString = bibtexEntry;

                        % Regular expression to capture key-value pairs
                        % This pattern looks for 'key = {value}' or 'key = value' structures
                        pattern = '\s*(?<key>\w+)\s*=\s*\{?(?<value>[^}]+)\}?';

                        % Use regexp to find all matches and return them as a structure array
                        matches = regexp(bibtexEntry, pattern, 'names');

                        pattern2 = '\s*pages\s*=\s*\{?(?<value>[^}]+)\}?';
                        matches2 = regexp(bibtexEntry, pattern2, 'names');
                        
                        temptab = struct2table(matches);
                        if length(matches2) && length(find(strcmp(temptab{:,1},'pages')))==0
                            matches(length(matches)+1).key = 'pages';
                            matches(length(matches)).value = matches2.value;
                        end

                        try bibtab = struct2table(matches);
                        catch
                        end
                    catch
                        set(lblCoreSearchStatus,'Visible','on','String','Error retrieving BibTeX entry for DOI');
                        %set(coreCiteSearchByDOIIn,'Visible','on')
                    end
                end
            catch
                set(lblCoreSearchStatus,'Visible','on','String','DOI look-up failed')
            end
            citeList = {''};
            citeList{1} = coreCiteIn.String;
            coreCiteAddIn.String = '';
            coreCiteApplyListIn.Items = citeList;
            set(lblCoreSearchStatus,'Visible','off')
        catch
            set(lblCoreSearchStatus,'Visible','on','String','Could not match core name')
        end

        set(coreCiteSearchByDOIIn,'Visible','on')
        set(lblCiteDOI,'Visible','on')
        set(lblCiteDOIEdit,'Visible','on')
        set(lblCiteTitle,'Visible','on')
        set(lblCiteTitleEdit,'Visible','on')
        set(lblCiteAuthor,'Visible','on')
        set(lblCiteAuthorEdit,'Visible','on')
        set(lblCiteJournal,'Visible','on')
        set(lblCiteJournalEdit,'Visible','on')
        set(lblCiteVolume,'Visible','on')
        set(lblCiteVolumeEdit,'Visible','on')
        set(lblCiteNumber,'Visible','on')
        set(lblCiteNumberEdit,'Visible','on')
        set(lblCitePage,'Visible','on')
        set(lblCitePageEdit,'Visible','on')
        set(lblCiteYear,'Visible','on')
        set(lblCiteYearEdit,'Visible','on')
        set(coreCiteApplyListIn,'Visible','on')
        set(lblCoreCiteAdd,'Visible','on')
        set(coreCiteAddIn,'Visible','on')
        set(coreCiteAddApplyIn,'Visible','on')
        set(lblCoreAddStatus,'Visible','on')

        if size(bibtab,1)>1
            doi_idx = find(strcmp(bibtab{:,1},'DOI'));
            if length(doi_idx)
                set(lblCiteDOIEdit,'String',bibtab{doi_idx,2})
            end
            if searchingByDOIinput == 1 || hasbib == 1
                title_idx = find(strcmp(bibtab{:,1},'title'));
                if length(title_idx)
                    set(lblCiteTitleEdit,'String',bibtab{title_idx,2})
                end
                author_idx = find(strcmp(bibtab{:,1},'author'));
                if length(author_idx)
                    set(lblCiteAuthorEdit,'String',bibtab{author_idx,2})
                end
                journal_idx = find(strcmp(bibtab{:,1},'journal'));
                if length(journal_idx)
                    set(lblCiteJournalEdit,'String',bibtab{journal_idx,2})
                end
                volume_idx = find(strcmp(bibtab{:,1},'volume'));
                if length(volume_idx)
                    set(lblCiteVolumeEdit,'String',bibtab{volume_idx,2})
                end
                number_idx = find(strcmp(bibtab{:,1},'number'));
                if length(number_idx)
                    set(lblCiteNumberEdit,'String',bibtab{number_idx,2})
                end
                page_idx = find(strcmp(bibtab{:,1},'pages'));
                if length(page_idx)
                    set(lblCitePageEdit,'String',bibtab{page_idx,2})
                end
                year_idx = find(strcmp(bibtab{:,1},'year'));
                if length(year_idx)
                    set(lblCiteYearEdit,'String',bibtab{year_idx,2})
                end
            end
        end
        set(coreCiteApplyIn,'Visible','on')
        set(makeLiPDIn2,'Visible','on')

        searchingByDOIinput = 0;

    end

%citationDirFile = [];
    function checkCite(src,event)

        set(editCiteCancelIn,'Visible','on')
        set(editDataCancelIn,'Visible','off')
        set(directSubmitMetaIn,'Visible','off')
        set(directSubmitDataIn,'Visible','off')
        set(directEditMetaIn,'Visible','off')
        set(directEditCiteIn,'Visible','off')
        set(directSubmitGoIn,'Visible','off')
        set(uiAbout3,'Enable','off')
        set(makeMapIn0,'Visible','off')

        set(lblCoreCite,'Visible','on')
        set(coreCiteIn,'Visible','on')
        set(coreCiteSearchIn,'Visible','on')
        %set(coreCiteApplyIn,'Visible','on')

        % try mget(cache1,'coral_directory_citations.txt',fullfile(selpath,'my_corals'));
        %     citationDirFile = importdata(fullfile(selpath,'my_corals','coral_directory_citations.txt'));
        % catch
        %     try
        %         cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
        %     catch
        %         try
        %             connectTimes = [1,2,3,5,10,60,60*12]; % minutes
        %             connectionEstablished = 0;
        %             for ij = 1:length(connectTimes)
        %                 if connectionEstablished == 0
        %                     if connectTimes(ij) == 1
        %                         waitText = [' ',num2str(connectTimes(ij)),' minute.']
        %                     else
        %                         waitText = [' ',num2str(connectTimes(ij)),' minutes.']
        %                     end
        %                     set(lblCoreSearchStatus,'Units','Pixels','Visible','on',...
        %                         'String',{'Error connecting to server.';strcat('Trying again in',waitText)})
        %                     pause(connectTimes(ij)*60)
        %                     try
        %                         cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
        %                         connectionEstablished = 1;
        %                         set(lblCoreSearchStatus,'Visible','off')
        %                     catch
        %                     end
        %                 end
        %             end
        %             if connectionEstablished == 0
        %                 zz = abjfl; % if we made it through end of loop, cause an error to display error code below
        %             end
        %         catch
        %             set(lblCoreSearchStatus,'Visible','on',...
        %                 'String',{'Error connecting to server. (code 046)';'Please try again later.'})
        %             while 1==1
        %                 pause
        %             end
        %         end
        %     end
            % 
            % cd(cache1,'coralct/CoralCache');
            % mget(cache1,'coral_directory_citations.txt',fullfile(selpath,'my_corals'));
            % close(cache1);
            % citationDirFile = importdata(fullfile(selpath,'my_corals','coral_directory_citations.txt'));
        % end

    end

editingMetaRow = 0;
    function directEditMeta(src,event)

        set(UserFig,'Visible','off')
        pause(0.001)

        [metafile2send,selpathmeta] = uigetfile({'*.xlsx'},'Choose metadata');
        set(UserFig,'Visible','on')
        if isequal(metafile2send,0), return, end

        set(directSubmitMetaIn,'Enable','off')
        set(directSubmitDataIn,'Enable','off')
        set(makeMapIn0,'Enable','off')
        set(directSubmitGoIn,'Enable','on')
        editingMetaRow = 1;

    end

    function directSubmitData(src,event)

        set(UserFig,'Visible','off')
        pause(0.001)

        [datafile2send,selpathdata] = uigetfile({'*.zip;*.tiff'},'Choose X-ray or CT scan');
        set(UserFig,'Visible','on')
        if isequal(datafile2send,0), return, end

        set(directSubmitDataIn,'Enable','off')
        set(directEditMetaIn,'Enable','off')
        set(directEditCiteIn,'Enable','off')
        set(makeMapIn0,'Enable','off')
        haveData = 1;
        if haveMeta == 1
            set(directSubmitGoIn,'Enable','on')
        end

    end

lblSendingDirect = [];
    function directSubmitGo(src,event)

        haveMeta = 0;
        haveData = 0;

        try
            setappdata(UserFig,'CoralBusy',true); freeMetaBusy=onCleanup(@()coralFreeBusy(UserFig));

            set(directSubmitGoIn,'Enable','off')
            set(editDataCancelIn,'Enable','off')
            set(uiAbout3,'Enable','off')

            try delete(lblSendingDirect)
            catch
            end
            lblSendingDirect = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Sending data...','Position',figscale*[720,80,250,40],...
                'BackgroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Units','normalized','Visible','on');

            pause(0.1)
            % read metadata
            [~,~,raw] = xlsread(fullfile(selpathmeta,metafile2send));
            [metaNet,metaWork,metaBase,metaCatalog,metaRelease]=coralEditStart();
            currentUsers=coralDemoRoster(metaNet,metaWork);
            [metaCandidate,standard]=coralMetadataBatch(metaCatalog,raw,editingMetaRow,currentUsers{1},saveFileName,admin);
            if ~standard
                coralMakeCatalog(metaCandidate,fullfile(metaWork,'new','coral_directory_master.txt'))
            end
            if ~editingMetaRow
                if standard
                    assert(metaCandidate.data(1,12)==1,'CoralCT:Upload','Standards require a CT archive.')
                    metaCandidate.data(1,1)=1;
                    uploadRow=2;
                else
                    uploadRow=size(metaCandidate.textdata,1);
                end
                [route,uploadFolder]=coralScanRemote(metaCandidate,uploadRow);
                isCTUpload=metaCandidate.data(uploadRow-1,12);
                assert((isCTUpload && strcmp(datafile2send,'dicoms.zip')) || (~isCTUpload && strcmp(datafile2send,'xray.tiff')),...
                    'CoralCT:Upload','Select dicoms.zip for CT or xray.tiff for an X-ray.')
                uploadFile=fullfile(selpathdata,datafile2send);
                assert(isfile(uploadFile) && dir(uploadFile).bytes>0,'CoralCT:Upload','Selected scan is empty or missing.')
                if isCTUpload
                    coralCheckScanZip(uploadFile)
                end
                uploadNet=connectScan(route);
                closeUpload=onCleanup(@()coralCloseRemote(uploadNet));
                cd(uploadNet,'coralct/hd1')
                folders=metaCandidate.textdata(uploadRow,[3 4 1 2]);
                if isempty(folders{4}), folders(4)=[]; end
                if isempty(folders{2}), folders(2)=[]; end
                alreadyThere=false;
                for ixFolder=1:numel(folders)
                    folderName=folders{ixFolder};
                    if route~=2, folderName(folderName==' ')='_'; end
                    coralLeaf(folderName)
                    entries=dir(uploadNet);
                    if ~isempty(entries) && any(strcmp({entries.name},folderName))
                        alreadyThere=ixFolder==numel(folders);
                    else
                        mkdir(uploadNet,folderName)
                    end
                    cd(uploadNet,folderName)
                end
                if alreadyThere
                    % Recover a prior upload whose catalog commit failed. Never
                    % overwrite any pre-existing scan or assume similar size means identical.
                    allowEntries=dir(uploadNet); allowNames={};
                    if ~isempty(allowEntries), allowNames={allowEntries.name}; end
                    allowNames=allowNames(~ismember(allowNames,{'.','..'}));
                    % A failed ZIP transfer may have created a still-empty folder.
                    alreadyThere=~(isCTUpload && ~standard && isempty(allowNames));
                end
                if alreadyThere
                    assert(~standard && isscalar(allowNames) && strcmp(allowNames{1},datafile2send),...
                        'CoralCT:Conflict','Scan folder already exists. Review its contents before retrying.')
                    coralCheckFile(uploadNet,datafile2send,uploadFile)
                elseif isCTUpload
                    coralSendScanZip(uploadNet,uploadFolder,uploadFile, ...
                        @(text)coralScanProgress(lblSendingDirect,text));
                    coralScanProgress(lblSendingDirect,'Updating CoralCache...')
                else
                    mput(uploadNet,uploadFile);
                end
                uploadedList=dir(uploadNet);
                remoteMatch=find(strcmp({uploadedList.name},datafile2send));
                assert(isscalar(remoteMatch) && uploadedList(remoteMatch).bytes==dir(uploadFile).bytes,...
                    'CoralCT:Upload','Scan transfer is incomplete. Check the server before retrying.')
            end
            if ~standard
                coralCommitCatalog(metaNet,metaWork,metaBase,metaCandidate);
                coralDir=metaCandidate;
            end
            successDirect=1;

            set(editDataCancelIn,'Enable','on')
            set(directSubmitGoIn,'Enable','off')
            set(directSubmitMetaIn,'Enable','on')
            set(directSubmitDataIn,'Enable','on')
            set(directEditMetaIn,'Enable','on')
            set(directEditCiteIn,'Enable','on')
            set(makeMapIn0,'Enable','on')
            haveMeta = 0;
            haveData = 0;
            if successDirect == 1
                set(lblSendingDirect,'Visible','off')
            end
            set(uiAbout3,'Enable','on')
        catch reason
            set(lblSendingDirect,'String',coralIssue(reason),'Visible','on')
            set([editDataCancelIn directSubmitMetaIn directSubmitDataIn directEditMetaIn directEditCiteIn makeMapIn0 uiAbout3],'Enable','on')
        end

        editingMetaRow = 0;

    end


    function editData(src,event)

        set(sendDataIn,'Visible','off')
        set(editDataIn,'Visible','off')
        set(sendDataFileIn,'Visible','off')
        set(sendXrayIn,'Visible','off')
        set(getMetaDataIn,'Visible','off')
        set(sendMetaDataIn,'Visible','off')
        set(sendVideoIn,'Visible','off')
        set(mainMenuIn,'Visible','off')
        set(lblThanksCT,'Visible','off')
        set(lblGotMeta,'Visible','off')
        set(lblThanksMeta,'Visible','off')
        set(lblOverwrite,'Visible','off')
        set(lblUploadError,'Visible','off')
        set(lblUploadError2,'Visible','off')

        set(editDataCancelIn,'Visible','on')
        set(convertTifIn,'Visible','on')
        set(resizeDicomsIn,'Visible','on')
        set(rotateDicomsIn,'Visible','on')
        set(cropDicomsIn0,'Visible','on')
        set(editDataCancelIn,'Visible','on')
        set(directSubmit0In,'Visible','off')

    end

    function editDataCancel(src,event)

        set(sendDataIn,'Visible','on')
        set(editDataIn,'Visible','on')
        set(sendDataFileIn,'Visible','on')
        set(sendXrayIn,'Visible','on')
        set(sendMetaDataIn,'Visible','on')
        set(getMetaDataIn,'Visible','on')
        set(sendVideoIn,'Visible','on')
        set(mainMenuIn,'Visible','on')

        set(editDataCancelIn,'Visible','off')
        set(convertTifIn,'Visible','off')
        set(resizeDicomsIn,'Visible','off')
        set(rotateDicomsIn,'Visible','off')
        set(cropDicomsIn0,'Visible','off')

        set(directSubmitMetaIn,'Enable','on')
        set(directSubmitDataIn,'Enable','on')
        set(directEditMetaIn,'Enable','on')
        set(directEditCiteIn,'Enable','on')
        set(directSubmit0In,'Visible','on') %ZZ turn back on for direct submission
        set(directSubmitIn,'Visible','off')
        set(htextLinkUserGuide,'Visible','off')
        set(directSubmitGoIn,'Visible','off')
        set(directSubmitMetaIn,'Visible','off')
        set(directSubmitDataIn,'Visible','off')
        set(directEditMetaIn,'Visible','off')
        set(directEditCiteIn,'Visible','off')
        set(lblSendingDirect,'Visible','off')
        set(uiAbout3,'Enable','on')

        set(makeMapIn0,'Enable','on')
        set(makeMapIn0,'Visible','off')

        set(cropDicomsInAxial,'Visible','off')
        set(cropDicomsInSagittal,'Visible','off')
        set(cropDicomsInCoronal,'Visible','off')
        
    end

    function rotateDicoms(src,event)

        set(UserFig,'Visible','off')
        pause(0.001)
        selpath3 = uigetdir;
        set(UserFig,'Visible','on')
        if isequal(selpath3,0), return, end

        set(resizeDicomsIn,'Visible','off')
        set(convertTifIn,'Visible','off')
        set(editDataCancelIn,'Visible','off')

        function editDataCancel3(src,event)
            set(editDataCancelIn,'Visible','on')
            set(editDataCancelIn3,'Visible','off')
            set(convertTifIn,'Visible','on')
            set(resizeDicomsIn,'Visible','on')
            set(rotateDicomsIn,'Visible','on')
            set(cropDicomsIn0,'Visible','on')
            set(htextRotate,'Visible','off')
            set(rotateSetIn,'Visible','off')
            set(launchRotateIn,'Visible','off')
        end

        editDataCancelIn3 = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Go back'},'Visible','on',...
            'Position',figscale*[715,120,250,60],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@editDataCancel3);

        set(resizeDicomsIn,'Visible','off')
        set(rotateDicomsIn,'Visible','off')
        set(cropDicomsIn0,'Visible','off')
        set(convertTifIn,'Visible','off')
        set(editDataCancelIn,'Visible','off')



        htextRotate = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',{'Permute dimensions';'(i.e. [3,2,1] flips the third';'dimension with the first)'},'Position',figscale*[725,340,300,80],...
            'BackgroundColor','none','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Units','normalized','Visible','on');

        rotateSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit','String','[3,2,1]',...
            'Position',figscale*[795,325,150,25],'Units','normalized','FontName','Arial');

        launchRotateIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
            'String',{'Go!'},'Visible','on',...
            'Position',figscale*[1000,240,60,60],'Units','normalized','BackgroundColor',[0.61,0.86,0.57],'ForegroundColor',[0,0,0],'FontSize',fsize1,'FontName','Arial','Callback',@launchRotate);

        function launchRotate(src,event)
            token = strtrim(rotateSetIn.String);
            if startsWith(token,'[') && endsWith(token,']'), token = token(2:end-1); end
            tokens = regexp(strtrim(token),'(?:\s*,\s*|\s+)','split');
            axesOrder = str2double(tokens);
            if ~isequal(sort(axesOrder),[1 2 3])
                uialert(UserFig,'Enter dimensions 1, 2 and 3 once each.','Invalid permutation')
                return
            end
            if runCoralPrep(selpath3,'rotated',axesOrder) && isgraphics(UserFig)
                editDataCancel3
            end
        end
    end


    function resizeDicoms(src,event)

        set(UserFig,'Visible','off')
        pause(0.001)
        selpath3 = uigetdir;
        set(UserFig,'Visible','on')
        if isequal(selpath3,0), return, end

        function editDataCancel2(src,event)
            set(editDataCancelIn,'Visible','on')
            set(editDataCancelIn2,'Visible','off')
            set(convertTifIn,'Visible','on')
            set(resizeDicomsIn,'Visible','on')
            set(rotateDicomsIn,'Visible','on')
            set(cropDicomsIn0,'Visible','on')
            set(htextFactor,'Visible','off')
            set(factorSetIn,'Visible','off')
            set(launchResizeIn,'Visible','off')
        end

        editDataCancelIn2 = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Go back'},'Visible','on',...
            'Position',figscale*[715,120,250,60],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@editDataCancel2);

        set(resizeDicomsIn,'Visible','off')
        set(convertTifIn,'Visible','off')
        set(editDataCancelIn,'Visible','off')
        set(rotateDicomsIn,'Visible','off')
        set(cropDicomsIn0,'Visible','off')



        htextFactor = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',{'Rescale factor (0-1)';'(i.e. 0.25 reduces image size';'by 4 in each dimension)'},'Position',figscale*[725,340,300,80],...
            'BackgroundColor','none','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Units','normalized','Visible','on');

        factorSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit','String',num2str(0.5),...
            'Position',figscale*[795,325,150,25],'Units','normalized','FontName','Arial');

        launchResizeIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
            'String',{'Go!'},'Visible','on',...
            'Position',figscale*[1000,240,60,60],'Units','normalized','BackgroundColor',[0.61,0.86,0.57],'ForegroundColor',[0,0,0],'FontSize',fsize1,'FontName','Arial','Callback',@launchResize);

        function launchResize(src,event)
            factor = str2double(factorSetIn.String);
            if ~isscalar(factor) || ~isreal(factor) || ~isfinite(factor) || factor<=0 || factor>1
                uialert(UserFig,'Enter a factor above 0 and at most 1.','Invalid scale')
                return
            end
            if runCoralPrep(selpath3,'resized',factor) && isgraphics(UserFig)
                editDataCancel2
            end
        end
    end

    function convertTif(src,event)

        set(UserFig,'Visible','off')
        pause(0.001)
        selpath3 = uigetdir;
        set(UserFig,'Visible','on')
        if isequal(selpath3,0), return, end

        function editDataCancel2(src,event)
            set(editDataCancelIn,'Visible','on')
            set(editDataCancelIn2,'Visible','off')
            set(convertTifIn,'Visible','on')
            set(resizeDicomsIn,'Visible','on')
            set(rotateDicomsIn,'Visible','on')
            set(cropDicomsIn0,'Visible','on')
            set(htextSlope,'Visible','off')
            set(slopeSetIn,'Visible','off')
            set(htextIntercept,'Visible','off')
            set(interceptSetIn,'Visible','off')
            set(htextSlope,'Visible','off')
            set(htextPixelSpace,'Visible','off')
            set(pixelSetIn,'Visible','off')
            set(htextSliceSpace,'Visible','off')
            set(sliceSetIn,'Visible','off')
            set(htextCoreName,'Visible','off')
            set(coreNameSetIn,'Visible','off')
            set(launchTifConversionIn,'Visible','off')
        end

        editDataCancelIn2 = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Go back'},'Visible','on',...
            'Position',figscale*[715,120,250,60],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@editDataCancel2);


        set(resizeDicomsIn,'Visible','off')
        set(convertTifIn,'Visible','off')
        set(editDataCancelIn,'Visible','off')
        set(rotateDicomsIn,'Visible','off')
        set(cropDicomsIn0,'Visible','off')



        htextSlope = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',{'Slope to rescale image intensity:'},'Position',figscale*[725,610,300,40],...
            'BackgroundColor','none','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Units','normalized','Visible','on');

        slopeSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit','String',num2str(0.000015259),...
            'Position',figscale*[775,595,150,25],'Units','normalized','FontName','Arial');

        htextIntercept = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',{'Intercept to rescale image intensity:'},'Position',figscale*[725,525,300,40],...
            'BackgroundColor','none','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Units','normalized','Visible','on');

        interceptSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit','String',num2str(0),...
            'Position',figscale*[775,510,150,25],'Units','normalized','FontName','Arial');

        htextPixelSpace = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',{'Pixel spacing (mm):'},'Position',figscale*[725,440,300,40],...
            'BackgroundColor','none','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Units','normalized','Visible','on');

        pixelSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit','String',num2str(0.0762),...
            'Position',figscale*[775,425,150,25],'Units','normalized','FontName','Arial');

        htextSliceSpace = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',{'Slice interval (mm):'},'Position',figscale*[725,355,300,40],...
            'BackgroundColor','none','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Units','normalized','Visible','on');

        sliceSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit','String',num2str(0.0762),...
            'Position',figscale*[775,340,150,25],'Units','normalized','FontName','Arial');

        htextCoreName = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',{'Core name:'},'Position',figscale*[725,270,300,40],...
            'BackgroundColor','none','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Units','normalized','Visible','on');

        coreNameSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit',...
            'Position',figscale*[775,255,150,25],'Units','normalized','FontName','Arial');

        launchTifConversionIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
            'String',{'Go!'},'Visible','on',...
            'Position',figscale*[1000,240,60,60],'Units','normalized','BackgroundColor',[0.61,0.86,0.57],'ForegroundColor',[0,0,0],'FontSize',fsize1,'FontName','Arial','Callback',@launchTifConversion);

        function launchTifConversion(src,event)
            params = struct('slope',str2double(slopeSetIn.String),'intercept',str2double(interceptSetIn.String), ...
                'pitch',str2double(pixelSetIn.String),'step',str2double(sliceSetIn.String),'name',strtrim(coreNameSetIn.String));
            values = [params.slope params.intercept params.pitch params.step];
            if numel(values)~=4 || ~isreal(values) || any(~isfinite(values)) || ...
                    params.slope==0 || params.pitch<=0 || params.step<=0
                uialert(UserFig,'Enter finite calibration values with a nonzero slope and positive spacings.','Invalid TIFF settings')
                return
            end
            if runCoralPrep(selpath3,'dicoms',params) && isgraphics(UserFig)
                editDataCancel2
            end
        end
    end


% Function for submitting CT data folder
    function sendDataFolder(src,event)

        set(UserFig,'Visible','off')
        set(sendDataIn,'Visible','off')
        set(editDataIn,'Visible','off')
        set(sendDataFileIn,'Visible','off')
        set(sendXrayIn,'Visible','off')
        set(getMetaDataIn,'Visible','off')
        set(sendMetaDataIn,'Visible','off')
        set(sendVideoIn,'Visible','off')
        set(mainMenuIn,'Visible','off')
        set(lblThanksCT,'Visible','off')
        set(lblGotMeta,'Visible','off')
        set(lblThanksMeta,'Visible','off')
        set(lblOverwrite,'Visible','off')
        set(lblUploadError,'Visible','off')
        set(lblUploadError2,'Visible','off')
        set(directSubmit0In,'Visible','off')
        pause(0.001)

        selpath3 = uigetdir;
        set(UserFig,'Visible','on')
        if isequal(selpath3,0), submitData([],[]); return, end
        file2send0 = strsplit(selpath3,filesep);
        file2send = file2send0{length(file2send0)};

        set(lblGracious,'String',{'CoralCache depends on your data!';'Thank you for sharing your data to help this community effort.'})

        lblSending = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Sending data...','Position',figscale*[720,80,250,40],...
            'BackgroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Units','normalized');

        pause(0.001)

        try checkcon = dir(cache1);
            cd(cache1,'submitted_data')
        catch
            try
                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
            catch
                try
                    connectTimes = [1 3]/60; % seconds expressed in minutes
                    connectionEstablished = 0;
                    for ij = 1:length(connectTimes)
                        if connectionEstablished == 0
                            if round(60*connectTimes(ij)) == 1
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' second.']
                            else
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' seconds.']
                            end
                            set(lblSending,'Units','Pixels','Visible','on',...
                                'String',{'Error connecting to server.';strcat('Trying again in',waitText)})
                            pause(connectTimes(ij)*60)
                            try
                                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
                                connectionEstablished = 1;
                                set(lblSending,'String','Sending data...')
                            catch
                            end
                        end
                    end
                    if connectionEstablished == 0
                        zz = abjfl; % if we made it through end of loop, cause an error to display error code below
                    end
                catch
                    set(lblSending,'Visible','on',...
                        'String',{'Error connecting to server. (code 031)';'Please try again later.'})
                    submitData([],[]); uialert(UserFig,'CoralCache is unavailable. Please try again.','CoralCT');return
                end
            end
            cd(cache1,'coralct/CoralCache')
            cd(cache1,'submitted_data')
        end

        %cd(cache1,'submitted_data')
        thisDir = dir(cache1);
        noDuplicate = 1;
        for iii = 1:length(thisDir)
            if strcmp(thisDir(iii).name,file2send)
                set(lblOverwrite,'Visible','on')
                noDuplicate = 0;
            end
        end

        try
            submission_code = round(rand([1,4])*10);
            submission_text = strcat([num2str(submission_code(1)),num2str(submission_code(2)),num2str(submission_code(3)),num2str(submission_code(4))]);
            C = [{UserSetIn.String}, {datetime('now')}, {file2send}];
            fid8 = fopen(fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            writecell(C,fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            pause(2)
            mput(cache1,fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            try fclose(fid8);
            catch
            end
            delete(fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
        catch
        end

        thisWorked = 0;
        if noDuplicate == 1
            try mput(cache1,selpath3);
                thisWorked = 1;
                set(lblThanksCT,'Visible','on','String','Thank you for sending your data!')
            catch
                set(lblUploadError,'Visible','on')
            end
        end

        set(sendDataIn,'Visible','on')
        set(editDataIn,'Visible','on')
        set(sendDataFileIn,'Visible','on')
        set(sendXrayIn,'Visible','on')
        set(getMetaDataIn,'Visible','on')
        set(sendMetaDataIn,'Visible','on')
        set(sendVideoIn,'Visible','on')
        set(mainMenuIn,'Visible','on')
        set(lblSending,'Visible','off')

        close(cache1)
        cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
        cd(cache1,'coralct/CoralCache')
        %if thisWorked == 1
            try
                try mget(cache1,'submission_log.csv',strcat(refPath));
                catch
                    try mget(cache1,'submission_log.csv',strcat(refPath));
                    catch
                    end
                end
                fid6 = fopen(fullfile(refPath,'submission_log.csv'));
                submitLog = textscan(fid6,'%s %s %s','Delimiter',',');
                try fclose(fid6);
                catch
                end
                n_submit_log = length(submitLog{1});
                submit_log_users = submitLog{1};
                submit_log_dates = submitLog{2};
                submit_log_cores = submitLog{3};
                submit_log_users{n_submit_log+1} = UserSetIn.String;
                if thisWorked == 1
                    submit_log_dates{n_submit_log+1} = datetime('now');
                else
                    submit_log_dates{n_submit_log+1} = 'unsuccessful';
                end
                submit_log_cores{n_submit_log+1} = file2send;
                C = [submit_log_users, submit_log_dates, submit_log_cores];
                fid7 = fopen(fullfile(refPath,'submission_log.csv'));
                writecell(C,fullfile(refPath,'submission_log.csv'));
                pause(2)
                mput(cache1,fullfile(refPath,'submission_log.csv'));
                try fclose(fid7);
                catch
                end
                delete(fullfile(refPath,'submission_log.csv'));
            catch
            end
        %end
    end

% Function for submitting CT data file
    function sendDataFile(src,event)

        set(UserFig,'Visible','off')
        set(sendDataIn,'Visible','off')
        set(editDataIn,'Visible','off')
        set(sendDataFileIn,'Visible','off')
        set(sendXrayIn,'Visible','off')
        set(getMetaDataIn,'Visible','off')
        set(sendMetaDataIn,'Visible','off')
        set(sendVideoIn,'Visible','off')
        set(mainMenuIn,'Visible','off')
        set(lblThanksCT,'Visible','off')
        set(lblGotMeta,'Visible','off')
        set(lblThanksMeta,'Visible','off')
        set(lblOverwrite,'Visible','off')
        set(lblUploadError,'Visible','off')
        set(lblUploadError2,'Visible','off')
        set(directSubmit0In,'Visible','off')
        pause(0.001)

        [file2send,selpath3] = uigetfile('.zip');
        set(UserFig,'Visible','on')
        if isequal(file2send,0), submitData([],[]); return, end

        set(lblGracious,'String',{'CoralCache depends on your data!';'Thank you for sharing your data to help this community effort.'})

        lblSending = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Sending data...','Position',figscale*[720,80,250,40],...
            'BackgroundColor','none','FontSize',fsize1-4,'FontName','Arial','Units','normalized');

        pause(0.001)

        try checkcon = dir(cache1);
            cd(cache1,'submitted_data')
        catch
            try
                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
            catch
                try
                    connectTimes = [1 3]/60; % seconds expressed in minutes
                    connectionEstablished = 0;
                    for ij = 1:length(connectTimes)
                        if connectionEstablished == 0
                            if round(60*connectTimes(ij)) == 1
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' second.']
                            else
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' seconds.']
                            end
                            set(lblSending,'Units','Pixels','Visible','on',...
                                'String',{'Error connecting to server.';strcat('Trying again in',waitText)})
                            pause(connectTimes(ij)*60)
                            try
                                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
                                connectionEstablished = 1;
                                set(lblSending,'String','Sending data...')
                            catch
                            end
                        end
                    end
                    if connectionEstablished == 0
                        zz = abjfl; % if we made it through end of loop, cause an error to display error code below
                    end
                catch
                    set(lblSending,'Visible','on',...
                        'String',{'Error connecting to server. (code 031)';'Please try again later.'})
                    submitData([],[]); uialert(UserFig,'CoralCache is unavailable. Please try again.','CoralCT');return
                end
            end
            cd(cache1,'coralct/CoralCache')
            cd(cache1,'submitted_data')
        end

        %cd(cache1,'submitted_data')
        thisDir = dir(cache1);
        noDuplicate = 1;
        for iii = 1:length(thisDir)
            if strcmp(thisDir(iii).name,file2send)
                set(lblOverwrite,'Visible','on')
                noDuplicate = 0;
            end
        end

        try
            submission_code = round(rand([1,4])*10);
            submission_text = strcat([num2str(submission_code(1)),num2str(submission_code(2)),num2str(submission_code(3)),num2str(submission_code(4))]);
            C = [{UserSetIn.String}, {datetime('now')}, {file2send}];
            fid8 = fopen(fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            writecell(C,fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            pause(2)
            mput(cache1,fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            try fclose(fid8);
            catch
            end
            delete(fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
        catch
        end

        thisWorked = 0;
        if noDuplicate == 1
            try
                coralSendScanZip(cache1,'coralct/CoralCache/submitted_data', ...
                    fullfile(selpath3,file2send),@(text)coralScanProgress(lblSending,text));
                thisWorked = 1;
                set(lblThanksCT,'Visible','on','String','Thank you for sending your CT data!')
            catch
                set(lblUploadError2,'Visible','on')
            end
        end

        set(sendDataIn,'Visible','on')
        set(editDataIn,'Visible','on')
        set(sendDataFileIn,'Visible','on')
        set(sendXrayIn,'Visible','on')
        set(getMetaDataIn,'Visible','on')
        set(sendMetaDataIn,'Visible','on')
        set(directSubmit0In,'Visible','on')
        set(sendVideoIn,'Visible','on')
        set(mainMenuIn,'Visible','on')
        set(lblSending,'Visible','off')

        close(cache1)
        cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
        cd(cache1,'coralct/CoralCache')

        %if thisWorked == 1
            try
                try mget(cache1,'submission_log.csv',strcat(refPath));
                catch
                    try mget(cache1,'submission_log.csv',strcat(refPath));
                    catch
                    end
                end
                fid6 = fopen(fullfile(refPath,'submission_log.csv'));
                submitLog = textscan(fid6,'%s %s %s','Delimiter',',');
                try fclose(fid6);
                catch
                end
                n_submit_log = length(submitLog{1});
                submit_log_users = submitLog{1};
                submit_log_dates = submitLog{2};
                submit_log_cores = submitLog{3};
                submit_log_users{n_submit_log+1} = UserSetIn.String;
                if thisWorked == 1
                    submit_log_dates{n_submit_log+1} = datetime('now');
                else
                    submit_log_dates{n_submit_log+1} = 'unsuccessful';
                end
                submit_log_cores{n_submit_log+1} = file2send;
                C = [submit_log_users, submit_log_dates, submit_log_cores];
                fid7 = fopen(fullfile(refPath,'submission_log.csv'));
                writecell(C,fullfile(refPath,'submission_log.csv'));
                pause(2)
                mput(cache1,fullfile(refPath,'submission_log.csv'));
                try fclose(fid7);
                catch
                end
                delete(fullfile(refPath,'submission_log.csv'));
            catch
            end
        %end

    end


% Function for submitting CT data file
    function sendMetaDataFile(src,event)

        set(UserFig,'Visible','off')
        set(sendDataIn,'Visible','off')
        set(editDataIn,'Visible','off')
        set(sendDataFileIn,'Visible','off')
        set(sendXrayIn,'Visible','off')
        set(getMetaDataIn,'Visible','off')
        set(sendMetaDataIn,'Visible','off')
        set(sendVideoIn,'Visible','off')
        set(mainMenuIn,'Visible','off')
        set(lblThanksCT,'Visible','off')
        set(lblGotMeta,'Visible','off')
        set(lblThanksMeta,'Visible','off')
        set(lblOverwrite,'Visible','off')
        set(lblUploadError,'Visible','off')
        set(lblUploadError2,'Visible','off')
        set(directSubmit0In,'Visible','off')
        
        pause(0.001)

        [file2send,selpath3] = uigetfile({'*.xlsx;*.csv;*.txt;*.xls'},'File Selector');
        set(UserFig,'Visible','on')
        if isequal(file2send,0), submitData([],[]); return, end

        set(lblGracious,'String',{'CoralCache depends on your data!';'Thank you for sharing your data to help this community effort.'})

        lblSending = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Sending data...','Position',figscale*[200,80,500,40],...
            'BackgroundColor','none','FontSize',fsize1-4,'FontName','Arial','Units','normalized');

        try checkcon = dir(cache1);
            cd(cache1,'submitted_data')
        catch
            try
                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
            catch
                try
                    connectTimes = [1 3]/60; % seconds expressed in minutes
                    connectionEstablished = 0;
                    for ij = 1:length(connectTimes)
                        if connectionEstablished == 0
                            if round(60*connectTimes(ij)) == 1
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' second.']
                            else
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' seconds.']
                            end
                            set(lblSending,'Units','Pixels','Visible','on',...
                                'String',{'Error connecting to server.';strcat('Trying again in',waitText)})
                            pause(connectTimes(ij)*60)
                            try
                                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
                                connectionEstablished = 1;
                                set(lblSending,'String','Sending data...')
                            catch
                            end
                        end
                    end
                    if connectionEstablished == 0
                        zz = abjfl; % if we made it through end of loop, cause an error to display error code below
                    end
                catch
                    set(lblSending,'Visible','on',...
                        'String',{'Error connecting to server. (code 031)';'Please try again later.'})
                    submitData([],[]); uialert(UserFig,'CoralCache is unavailable. Please try again.','CoralCT');return
                end
            end
            cd(cache1,'coralct/CoralCache')
            cd(cache1,'submitted_data')
        end

        %cd(cache1,'submitted_data')
        thisDir = dir(cache1);
        noDuplicate = 1;
        for iii = 1:length(thisDir)
            if strcmp(thisDir(iii).name,file2send)
                set(lblOverwrite,'Visible','on')
                noDuplicate = 0;
            end
        end

        try
            submission_code = round(rand([1,4])*10);
            submission_text = strcat([num2str(submission_code(1)),num2str(submission_code(2)),num2str(submission_code(3)),num2str(submission_code(4))]);
            C = [{UserSetIn.String}, {datetime('now')}, {file2send}];
            fid8 = fopen(fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            writecell(C,fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            pause(2)
            mput(cache1,fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            try fclose(fid8);
            catch
            end
            delete(fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
        catch
        end

        thisWorked = 0;
        if noDuplicate == 1
            try mput(cache1,fullfile(selpath3,file2send));
                thisWorked = 1;
                set(lblThanksCT,'Visible','on','String','Thank you for sending your metadata!')
            catch
                set(lblUploadError2,'Visible','on')
            end
        end

        set(sendDataIn,'Visible','on')
        set(editDataIn,'Visible','on')
        set(sendDataFileIn,'Visible','on')
        set(sendXrayIn,'Visible','on')
        set(getMetaDataIn,'Visible','on')
        set(sendMetaDataIn,'Visible','on')
        set(sendVideoIn,'Visible','on')
        set(mainMenuIn,'Visible','on')
        set(lblSending,'Visible','off')
        set(directSubmit0In,'Visible','on')

        close(cache1)
        cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
        cd(cache1,'coralct/CoralCache');
        %if thisWorked == 1
            try
                try mget(cache1,'submission_log.csv',strcat(refPath));
                catch
                    try mget(cache1,'submission_log.csv',strcat(refPath));
                    catch
                    end
                end
                fid6 = fopen(fullfile(refPath,'submission_log.csv'));
                submitLog = textscan(fid6,'%s %s %s','Delimiter',',');
                try fclose(fid6);
                catch
                end
                n_submit_log = length(submitLog{1});
                submit_log_users = submitLog{1};
                submit_log_dates = submitLog{2};
                submit_log_cores = submitLog{3};
                submit_log_users{n_submit_log+1} = UserSetIn.String;
                if thisWorked == 1
                    submit_log_dates{n_submit_log+1} = datetime('now');
                else
                    submit_log_dates{n_submit_log+1} = 'unsuccessful';
                end
                submit_log_cores{n_submit_log+1} = file2send;
                C = [submit_log_users, submit_log_dates, submit_log_cores];
                fid7 = fopen(fullfile(refPath,'submission_log.csv'));
                writecell(C,fullfile(refPath,'submission_log.csv'));
                pause(2)
                mput(cache1,fullfile(refPath,'submission_log.csv'));
                try fclose(fid7);
                catch
                end
                delete(fullfile(refPath,'submission_log.csv'));
            catch
            end
        %end

    end

    function sendXrayFile(src,event)

        set(UserFig,'Visible','off')
        set(sendDataIn,'Visible','off')
        set(editDataIn,'Visible','off')
        set(sendDataFileIn,'Visible','off')
        set(sendXrayIn,'Visible','off')
        set(getMetaDataIn,'Visible','off')
        set(sendMetaDataIn,'Visible','off')
        set(sendVideoIn,'Visible','off')
        set(mainMenuIn,'Visible','off')
        set(lblThanksCT,'Visible','off')
        set(lblGotMeta,'Visible','off')
        set(lblThanksMeta,'Visible','off')
        set(lblOverwrite,'Visible','off')
        set(lblUploadError,'Visible','off')
        set(lblUploadError2,'Visible','off')
        set(directSubmit0In,'Visible','off')
        pause(0.001)

        [file2send,selpath3] = uigetfile({'*.tiff;*.tif;*.png;*.jpg'},'File Selector');
        set(UserFig,'Visible','on')
        if isequal(file2send,0), submitData([],[]); return, end

        set(lblGracious,'String',{'CoralCache depends on your data!';'Thank you for sharing your data to help this community effort.'})

        lblSending = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Sending data...','Position',figscale*[200,80,500,40],...
            'BackgroundColor','none','FontSize',fsize1-4,'FontName','Arial','Units','normalized');

        try checkcon = dir(cache1);
            cd(cache1,'submitted_data')
        catch
            try
                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
            catch
                try
                    connectTimes = [1 3]/60; % seconds expressed in minutes
                    connectionEstablished = 0;
                    for ij = 1:length(connectTimes)
                        if connectionEstablished == 0
                            if round(60*connectTimes(ij)) == 1
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' second.']
                            else
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' seconds.']
                            end
                            set(lblSending,'Units','Pixels','Visible','on',...
                                'String',{'Error connecting to server.';strcat('Trying again in',waitText)})
                            pause(connectTimes(ij)*60)
                            try
                                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
                                connectionEstablished = 1;
                                set(lblSending,'String','Sending data...')
                            catch
                            end
                        end
                    end
                    if connectionEstablished == 0
                        zz = abjfl; % if we made it through end of loop, cause an error to display error code below
                    end
                catch
                    set(lblSending,'Visible','on',...
                        'String',{'Error connecting to server. (code 031)';'Please try again later.'})
                    submitData([],[]); uialert(UserFig,'CoralCache is unavailable. Please try again.','CoralCT');return
                end
            end
            cd(cache1,'coralct/CoralCache')
            cd(cache1,'submitted_data')
        end

        %cd(cache1,'submitted_data')
        thisDir = dir(cache1);
        noDuplicate = 1;
        for iii = 1:length(thisDir)
            if strcmp(thisDir(iii).name,file2send)
                set(lblOverwrite,'Visible','on')
                noDuplicate = 0;
            end
        end

        try
            submission_code = round(rand([1,4])*10);
            submission_text = strcat([num2str(submission_code(1)),num2str(submission_code(2)),num2str(submission_code(3)),num2str(submission_code(4))]);
            C = [{UserSetIn.String}, {datetime('now')}, {file2send}];
            fid8 = fopen(fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            writecell(C,fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            pause(2)
            mput(cache1,fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
            try fclose(fid8);
            catch
            end
            delete(fullfile(refPath,strcat('new_submission_attempt_',submission_text,'.csv')));
        catch
        end

        thisWorked = 0;
        if noDuplicate == 1
            try mput(cache1,fullfile(selpath3,file2send));
                thisWorked = 1;
                set(lblThanksCT,'Visible','on','String','Thank you for sending your X-ray data!')
            catch
                set(lblUploadError2,'Visible','on')
            end
        end

        set(sendDataIn,'Visible','on')
        set(editDataIn,'Visible','on')
        set(sendDataFileIn,'Visible','on')
        set(sendXrayIn,'Visible','on')
        set(getMetaDataIn,'Visible','on')
        set(sendMetaDataIn,'Visible','on')
        set(sendVideoIn,'Visible','on')
        set(mainMenuIn,'Visible','on')
        set(lblSending,'Visible','off')
        set(directSubmit0In,'Visible','on')

        close(cache1)
        cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
        cd(cache1,'coralct/CoralCache');
        %if thisWorked == 1
            try
                try mget(cache1,'submission_log.csv',strcat(refPath));
                catch
                    try mget(cache1,'submission_log.csv',strcat(refPath));
                    catch
                    end
                end
                fid6 = fopen(fullfile(refPath,'submission_log.csv'));
                submitLog = textscan(fid6,'%s %s %s','Delimiter',',');
                try fclose(fid6);
                catch
                end
                n_submit_log = length(submitLog{1});
                submit_log_users = submitLog{1};
                submit_log_dates = submitLog{2};
                submit_log_cores = submitLog{3};
                submit_log_users{n_submit_log+1} = UserSetIn.String;
                if thisWorked == 1
                    submit_log_dates{n_submit_log+1} = datetime('now');
                else
                    submit_log_dates{n_submit_log+1} = 'unsuccessful';
                end
                submit_log_cores{n_submit_log+1} = file2send;
                C = [submit_log_users, submit_log_dates, submit_log_cores];
                fid7 = fopen(fullfile(refPath,'submission_log.csv'));
                writecell(C,fullfile(refPath,'submission_log.csv'));
                pause(2)
                mput(cache1,fullfile(refPath,'submission_log.csv'));
                try fclose(fid7);
                catch
                end
                delete(fullfile(refPath,'submission_log.csv'));
            catch
            end
        %end

    end

lblGotMeta = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Check your downloads folder.','Position',figscale*[715,330,250,50],...
    'BackgroundColor','none','FontSize',fsize1-4,'FontName','Arial','Units','normalized','Visible','off');

    function getMetaDataTemplate(src,event)

        set(getMetaDataIn,'Visible','off')

        try checkcon = dir(cache1);
        catch
            try
                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
            catch
                try
                    connectTimes = [1 3]/60; % seconds expressed in minutes
                    connectionEstablished = 0;
                    for ij = 1:length(connectTimes)
                        if connectionEstablished == 0
                            if round(60*connectTimes(ij)) == 1
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' second.']
                            else
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' seconds.']
                            end
                            set(lblThanksCT,'Units','Pixels','Visible','on',...
                                'String',{'Error connecting to server.';strcat('Trying again in',waitText)})
                            pause(connectTimes(ij)*60)
                            try
                                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
                                connectionEstablished = 1;
                                set(lblThanksCT,'String','Downloading...')
                            catch
                            end
                        end
                    end
                    if connectionEstablished == 0
                        zz = abjfl; % if we made it through end of loop, cause an error to display error code below
                    end
                catch
                    set(lblThanksCT,'Visible','on',...
                        'String',{'Error connecting to server. (code 032)';'Please try again later.'})
                    submitData([],[]); uialert(UserFig,'CoralCache is unavailable. Please try again.','CoralCT');return
                end
            end
            cd(cache1,'coralct/CoralCache')
        end

        try
            if ismac
                dlDir=fullfile(getenv('HOME'),'Downloads');
                mget(cache1,'metadata_template.xlsx',dlDir)
            else
                dlDir = fullfile(getenv('USERPROFILE'), 'Downloads');
                mget(cache1,'metadata_template.xlsx',dlDir)
            end
        checkTemplate=dir(fullfile(dlDir,'metadata_template.xlsx')); assert(~isempty(checkTemplate) && checkTemplate.bytes>0)
            set(lblGotMeta,'Visible','on','String','Check your downloads folder.')
        catch
            set(lblGotMeta,'Visible','on','String',{'Download unsuccessful.';'Go to www.coralct.org'})
        end

    end

    function textOut = videoLabel(vid_num)
        if vid_num == 1
            textOut = 'Video: Core CS28 in the Coral Sea: Tom DeCarlo and Sanna Persson';
        elseif vid_num == 2
            textOut = 'Video: Core CS14 in the Coral Sea: Tom DeCarlo and Sanna Persson';
        elseif vid_num == 3
            textOut = 'Video: Core CS04 in the Coral Sea: Tom DeCarlo and Sanna Persson';
        elseif vid_num == 4
            textOut = 'Video: Core CS28 in the Coral Sea: Tom DeCarlo and Sanna Persson';
        elseif vid_num == 5
            textOut = 'Video: Juan Pablo D''Olivo';
        end
    end

% Function for submitting CT data file
    function sendVideoFile(src,event)

        set(UserFig,'Visible','off')
        set(sendDataIn,'Visible','off')
        set(editDataIn,'Visible','off')
        set(sendDataFileIn,'Visible','off')
        set(sendXrayIn,'Visible','off')
        set(getMetaDataIn,'Visible','off')
        set(sendMetaDataIn,'Visible','off')
        set(sendVideoIn,'Visible','off')
        set(mainMenuIn,'Visible','off')
        set(lblThanksCT,'Visible','off')
        set(lblGotMeta,'Visible','off')
        set(lblThanksMeta,'Visible','off')
        set(lblOverwrite,'Visible','off')
        set(lblUploadError,'Visible','off')
        set(lblUploadError2,'Visible','off')
        set(directSubmit0In,'Visible','off')
        pause(0.001)

        [file2send,selpath3] = uigetfile({'*.avi;*.mov;*.mp4;*.ogg;*.oga'},'File Selector');
        set(UserFig,'Visible','on')
        if isequal(file2send,0), submitData([],[]); return, end

        set(lblGracious,'String',{'CoralCache depends on your data!';'Thank you for sharing your data to help this community effort.'})

        lblSending = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Sending data...','Position',figscale*[720,80,250,40],...
            'BackgroundColor','none','FontSize',fsize1-4,'FontName','Arial','Units','normalized');

        pause(0.001)

        try checkcon = dir(cache1);
            cd(cache1,'submitted_data')
        catch
            try
                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
            catch
                try
                    connectTimes = [1 3]/60; % seconds expressed in minutes
                    connectionEstablished = 0;
                    for ij = 1:length(connectTimes)
                        if connectionEstablished == 0
                            if round(60*connectTimes(ij)) == 1
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' second.']
                            else
                                waitText = [' ',num2str(round(60*connectTimes(ij))),' seconds.']
                            end
                            set(lblSending,'Units','Pixels','Visible','on',...
                                'String',{'Error connecting to server.';strcat('Trying again in',waitText)})
                            pause(connectTimes(ij)*60)
                            try
                                cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
                                connectionEstablished = 1;
                                set(lblSending,'String','Sending data...')
                            catch
                            end
                        end
                    end
                    if connectionEstablished == 0
                        zz = abjfl; % if we made it through end of loop, cause an error to display error code below
                    end
                catch
                    set(lblSending,'Visible','on',...
                        'String',{'Error connecting to server. (code 031)';'Please try again later.'})
                    submitData([],[]); uialert(UserFig,'CoralCache is unavailable. Please try again.','CoralCT');return
                end
            end
            cd(cache1,'coralct/CoralCache')
            cd(cache1,'submitted_data')
        end

        %cd(cache1,'submitted_data')
        thisDir = dir(cache1);
        noDuplicate = 1;
        for iii = 1:length(thisDir)
            if strcmp(thisDir(iii).name,file2send)
                set(lblOverwrite,'Visible','on')
                noDuplicate = 0;
            end
        end

        thisWorked = 0;
        if noDuplicate == 1
            try mput(cache1,fullfile(selpath3,file2send));
                thisWorked = 1;
                set(lblThanksCT,'Visible','on','String','Thank you for sending your video!')
            catch
                set(lblUploadError2,'Visible','on')
            end
        end

        set(sendDataIn,'Visible','on')
        set(editDataIn,'Visible','on')
        set(sendDataFileIn,'Visible','on')
        set(sendXrayIn,'Visible','on')
        set(getMetaDataIn,'Visible','on')
        set(sendMetaDataIn,'Visible','on')
        set(sendVideoIn,'Visible','on')
        set(mainMenuIn,'Visible','on')
        set(directSubmit0In,'Visible','on')
        set(lblSending,'Visible','off')

        close(cache1)
        cache1 = sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
        cd(cache1,'coralct/CoralCache')

        if thisWorked == 1
            try
                try mget(cache1,'submission_log.csv',strcat(refPath));
                catch
                    try mget(cache1,'submission_log.csv',strcat(refPath));
                    catch
                    end
                end
                fid6 = fopen(fullfile(refPath,'submission_log.csv'));
                submitLog = textscan(fid6,'%s %s %s','Delimiter',',');
                try fclose(fid6);
                catch
                end
                n_submit_log = length(submitLog{1});
                submit_log_users = submitLog{1};
                submit_log_dates = submitLog{2};
                submit_log_cores = submitLog{3};
                submit_log_users{n_submit_log+1} = UserSetIn.String;
                submit_log_dates{n_submit_log+1} = datetime('now');
                submit_log_cores{n_submit_log+1} = file2send;
                C = [submit_log_users, submit_log_dates, submit_log_cores];
                fid7 = fopen(fullfile(refPath,'submission_log.csv'));
                writecell(C,fullfile(refPath,'submission_log.csv'));
                pause(2)
                mput(cache1,fullfile(refPath,'submission_log.csv'));
                try fclose(fid7);
                catch
                end
                delete(fullfile(refPath,'submission_log.csv'));
            catch
            end
        end

    end


% Create worldmap to view cores
h_map1 = uiaxes(UserFig,'Units','Pixels','Position',figscale*[100 395 450 275],'Color','none','Visible','off','Units','normalized');
h_map1.InteractionOptions.DatatipsSupported = 'off';
h_map1.InteractionOptions.ZoomSupported = "off";
h_map1.InteractionOptions.PanSupported = "off";
h_map1.Toolbar.Visible = 'off';
figtemp1 = figure('Visible','off','Units','pixels');
figtemp2 = figure('Visible','off','Units','pixels');
pRegionMap = [];
pSubRegionMap = [];
coralName = [];
latestMap1 = 'World';
latestMap2 = [];
pCore = []; % handle for selected core plot
displayCoreMarker=[];
pRegion = []; % handle for regional inset box
regionBoxExists = 0; % toggle for whether we have an inset box plotted
choosingCore = 0; % toggle for whether we are just changing core or updating maps

% Create map to show chosen zoomed-in areas
h_map2 = uiaxes(UserFig,'Units','Pixels','Position',figscale*[100 75 450 275],'Visible','off','Color','none','Units','normalized');
h_map2.InteractionOptions.DatatipsSupported = 'off';
h_map2.InteractionOptions.ZoomSupported = "off";
h_map2.InteractionOptions.PanSupported = "off";
h_map2.Toolbar.Visible = 'off';

lblMapClick = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','','Visible','off',...
    'Position',figscale*[100, 350, 180, 100],'BackgroundColor',themeColor2,...
    'FontSize',fsize1,'FontName','Arial',...
    'Units','normalized');
%lblMapClick = [];
    function updateMap
        set(h_preview,'Visible','off') % turn off the preview axes since it will cover the maps
        set(h_map_cover,'Visible','off') % turn off the preview axes since it will cover the maps
        if preview_exists == 1
            delete(p_preview);
            preview_exists = 0;
        end
        if ~mapsEnabled, return, end
        if ~isempty(displayCoreMarker)
            delete(displayCoreMarker(isgraphics(displayCoreMarker)))
            displayCoreMarker=[];
        end
        if choosingCore
            showCoreMarker()
            return
        end
        if ~isempty(pCore)
            delete(pCore(isgraphics(pCore)))
            pCore=[];
        end
        if isempty(h_map2.Children), latestMap2=[]; end
        subregionKey=[currentRegion{1} '/' currentSubRegion{1}];
        % create a box that hides plots, while they are loading
        if choosingCore == 0
            h_map3 = uiaxes(UserFig,'Units','Pixels','Position',figscale*[70 40 500 640],'Color',themeColor2,'Units','normalized');
            patch(h_map3,[0,1],[0,1],themeColor2,'EdgeColor','none')
            set(h_map3,'Xlim',[0,1],'YLim',[0,1],'XTick',[],'YTick',[],'xcolor',themeColor2,'ycolor',themeColor2)
            h_map3.InteractionOptions.DatatipsSupported = 'off';
            h_map3.InteractionOptions.ZoomSupported = "off";
            h_map3.InteractionOptions.PanSupported = "off";
            h_map3.Toolbar.Visible = 'off';
            set(lblMapClick,'String','Map loading...','Visible','on')
            drawnow
        end

        set(0,'CurrentFigure',figtemp1);
        if ~isempty(currentSubRegion{1}) && ~strcmp(currentSubRegion{1},' ') % then a subregion is selected
            % do we already have it plotted?
            if ~strcmp(latestMap1,currentRegion)
                % plot the region here
                plotRegion

                % keep track of what was most recently plotted
                latestMap1 = currentRegion;
            end
            % add box showing region
            if ~strcmp(latestMap2,subregionKey)
                addSubRegionBox
                delete(h_map1.Children)
                try
                axcopy = copyobj(pRegionMap.Children,h_map1);
                h_map1.PlotBoxAspectRatio = pRegionMap.PlotBoxAspectRatio;
                catch
                end
            end
        else % otherwise, plot worldmap
            % do we already have it plotted?
            if ~strcmp(latestMap1,'World')
                % plot the region here
                plotWorld

                % keep track of what was most recently plotted
                latestMap1 = 'World';
            end
            % add box showing region
            addRegionBox
            delete(h_map1.Children)
            axcopy = copyobj(pWorldMap.Children,h_map1);
            h_map1.PlotBoxAspectRatio = pWorldMap.PlotBoxAspectRatio;
        end
        set(0,'CurrentFigure',figtemp2);
        if ~isempty(currentSubRegion{1}) && ~strcmp(currentSubRegion{1},' ') % then a subregion is selected
            % do we already have it plotted?
            if ~strcmp(latestMap2,subregionKey)
                % plot the region here
                plotSubRegion
                delete(h_map2.Children)
                try
                axcopy = copyobj(pSubRegionMap.Children,h_map2);
                h_map2.PlotBoxAspectRatio = pSubRegionMap.PlotBoxAspectRatio;
                catch
                end

                % keep track of what was most recently plotted
                latestMap2 = subregionKey;
            end
        else % otherwise, plot the current region
            % do we already have it plotted?
            if ~strcmp(latestMap2,currentRegion)
                % plot the region here
                plotRegion

                delete(h_map2.Children)
                try
                axcopy = copyobj(pRegionMap.Children,h_map2);
                h_map2.PlotBoxAspectRatio = pRegionMap.PlotBoxAspectRatio;
                catch
                end

                % keep track of what was most recently plotted
                latestMap2 = currentRegion;
            end
        end



        % remove the hiding box and delete the loading label
        if choosingCore == 0
            delete(h_map3)
            set(lblMapClick,'Visible','off')
            drawnow
        end

        set(figtemp1,'Visible','off')
        set(figtemp2,'Visible','off')
        uistack(UserFig)
    end
    function showCoreMarker()
        if ~isempty(pCore)
            delete(pCore(isgraphics(pCore)))
            pCore=[];
        end
        if isempty(coralName) || strcmp(coralName,'Download all') || isempty(h_map2.Children), return, end
        dirIdx=scopedRows(coralName);
        if isempty(dirIdx), return, end
        try
            set(0,'CurrentFigure',figtemp2)
            pCore=plotm(coralDir.data(dirIdx(1),3),coralDir.data(dirIdx(1),4),'ko',...
                'MarkerEdgeColor','k','MarkerFaceColor',[0.2,0.2,0.8],'MarkerSize',12);
            displayCoreMarker=copyobj(pCore,h_map2);
        catch
            % Missing coastline data must not prevent opening a scan.
        end
        set(figtemp2,'Visible','off')
        uistack(UserFig)
    end

    function mapData=readShoreline(label)
        coralScanComponent(label,false)
        localName=['shorelines_' label '.mat'];
        mapFolder=fullfile(selpath,'my_map_data');
        candidates={localName,fullfile(mapFolder,localName)};
        for attempt=1:numel(candidates)
            try
                mapData=load(candidates{attempt},'shorelines','boxLat','boxLon');
                if all(isfield(mapData,{'shorelines','boxLat','boxLon'})), return, end
            catch
            end
        end
        if ~isfolder(mapFolder), mkdir(mapFolder), end
        mapStage=newLoginStage(mapFolder);
        removeStage=onCleanup(@() removeLoginStage(mapStage));
        mapConnection=connectScan(3);
        closeMapConnection=onCleanup(@() close(mapConnection));
        cd(mapConnection,'coralct/CoralCache')
        remoteName=strrep(localName,' ','_');
        enteredFolder=false;
        try
            cd(mapConnection,'shorelines')
            enteredFolder=true;
            mget(mapConnection,remoteName,mapStage);
        catch
            % Earlier deployments kept regional files in the catalog folder.
            if enteredFolder, cd(mapConnection,'..'), end
            mget(mapConnection,remoteName,mapStage);
        end
        mapPath=fullfile(mapStage,remoteName);
        mapData=load(mapPath,'shorelines','boxLat','boxLon');
        if ~all(isfield(mapData,{'shorelines','boxLat','boxLon'}))
            error('CoralCT:Map','Incomplete shoreline file.')
        end
        movefile(mapPath,fullfile(mapFolder,localName),'f')
    end

    function plotRegion
        pRegionMap=plotShoreline(currentRegion{1});
    end

    function plotSubRegion
        pSubRegionMap=plotShoreline(currentSubRegion{1});
    end

    function mapHandle=plotShoreline(label)
        mapHandle=[];
        try
            coastline=readShoreline(label);
            mapHandle=worldmap(coastline.boxLat,coastline.boxLon);
            hold on
            for shoreIndex=1:numel(coastline.shorelines)
                segment=coastline.shorelines(shoreIndex);
                patchm(segment.Lat(1:end-1),segment.Lon(1:end-1),[0 0 0])
            end
            plotm(coralDir.data(:,3),coralDir.data(:,4),'ko','MarkerEdgeColor','k',...
                'MarkerFaceColor',[0.96,0.51,0.58],'MarkerSize',10);
        catch
            set(lblMapClick,'Visible','on','String','Map unavailable')
        end
    end

    function showSampleWorld()
        % A missing Mapping Toolbox must not block the sample selector.
        % Noninteractive MATLAB batch sessions have no desktop map window.
        if ~mapsEnabled, return, end
        try
            set(0,'CurrentFigure',figtemp1);
            plotWorld()
            copyobj(pWorldMap.Children,h_map1);
        catch
            mapsEnabled=false;
            set(lblMapClick,'Visible','on','String','Map unavailable')
        end
    end

    function plotWorld

        pWorldMap = worldmap([-90 90],[20 380]);
        plabel('off')
        mlabel('off')
        hold on
        %geoshow('landareas.shp', 'FaceColor', [0 0 0])
        load('coastlines.mat')
        patchm(coastlat,coastlon,'k','EdgeColor','none')
        plotm(coralDir.data(:,3),coralDir.data(:,4),'ko','MarkerEdgeColor','k', 'MarkerFaceColor',[0.96,0.51,0.58]);

    end

    function addRegionBox
        drawLocationBox(currentRegion{1})
    end

    function addSubRegionBox
        drawLocationBox(currentSubRegion{1})
    end

    function drawLocationBox(label)
        if regionBoxExists && ~isempty(pRegion), delete(pRegion(isgraphics(pRegion))), end
        regionBoxExists=0;
        try
            bounds=readShoreline(label);
            pRegion=plotm(bounds.boxLat([1 1 2 2 1]),bounds.boxLon([1 2 2 1 1]),'r-','LineWidth',2);
            regionBoxExists=1;
        catch
            % No map is required to locate or authorize a scan.
        end
    end

dispName=coralSavedCaption(fullfile(selpath,'my_corals','current_scan'));

% create button for this
openLastIn = coralUi(@uicontrol,figscale,[16 860 730 208 60],UserFig,'Style','pushbutton',...
    'String',{'Open last scan';strcat('(',dispName,')')},'Visible','off',...
    'Position',figscale*[860,730,160,60],'Units','normalized','BackgroundColor',[255, 199, 69]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@openLast);
coralLastScanCaption(openLastIn,dispName,figscale)

% Function to import the last scan that's in the 'dicoms' folder
    function openLast(src,event)
        openLocalScan(fullfile(selpath,'my_corals','current_scan'))
    end

    function openLocalScan(scanRoot)
        try
            [localName,localPart,localCT,localFolder]=coralLocalIdentity(scanRoot);
            localTextRow=requireScanAccess(localName,localPart);
            if ~isequal(double(localCT),coralDir.data(localTextRow-1,12))
                error('CoralCT:InvalidSection','The saved image type does not match the selected section.')
            end
        catch openingProblem
            reportScanError(openingProblem)
            return
        end
        view_only=0;
        dataMode=0;
        coralName=localName;
        sectionName=localPart;
        ct=double(localCT);
        fileOpen=localFolder;
        findCoralMetadata(coralName,sectionName)
        saveName=[saveFileName '_'];
        areDataUnlocked=1;

        % Turn visibility off for all the core-selection drop-down menus
        set(regionIn,'Visible','off')
        set(subRegionIn,'Visible','off')
        set(coreIn,'Visible','off')
        set(UserSetIn,'Visible','off')
        set(startIn,'Visible','off')
        set(htextLocked,'Visible','off')
        set(previewIn,'Visible','off')
        set(htextUser,'Visible','off')
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            set(userProfileIn,'Visible','off')
            set(coreDirIn,'Visible','off')
        end
        set(htextSave,'Visible','off')
        set(saveDataIn,'Visible','off')
        try
            set(sectionIn,'Visible','off')
        catch
        end
        set(openLastIn,'Visible','off')
        set(htextsubRegion,'Visible','off')
        set(htextCore,'Visible','off')
        set(htextSection,'Visible','off')
        set(htextRegion,'Visible','off')
        set(coreIn,'Visible','off')
        set(openChooseIn, 'Visible','off')
        set(fileSizePreview,'Visible','off')
        set(dataModeLabel,'Visible','off');
        set(getDataIn,'Visible','off')
        set(SubmitDataIn,'Visible','off')
        set(calibCurveIn,'Visible','off')
        set(htextLink4,'Visible','off')

        map_cover = patch(h_map_cover,[0,1],[0,1],themeColor2,'EdgeColor','none');
        set(h_preview,'Visible','off')
        delete(h_preview)
        if preview_exists == 1
            delete(p_preview);
            preview_exists = 0;
        end

        delete(h_map1)
        delete(h_map2)
        delete(h_map_cover)
        pause(0.01)

        set(lblOpeningError,'Visible','off')



        set(startIn,'Visible','off')
        lblOpening = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','Opening data...','Position',[figscale*200,figscale*150,500,figscale*20],...
            'BackgroundColor',themeColor2,'FontSize',fsize1-4,'FontName','Arial','Units','normalized');

        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            rng('shuffle')
            rand_vid = round(rand(1)*(n_loading_vids-1))+1;
            dispVid = coralLoadingMovie(UserFig,resourceRoot,'core',rand_vid,figscale);
            lblVideo = coralUi(@uicontrol,min(1,figscale),12,UserFig,'Style','text','String',videoLabel(rand_vid),'Position',[figscale*200,figscale*216,500,max(16,figscale*27)],...
                'FontSize',fsize1-4,'FontName','Arial','Units','normalized','BackgroundColor','none');
        end

        pause(0.001)

        set(lblOpening,'Visible','off')
        ensureScanAxes()
        try
            if ct, loadData, else, loadXray, end
            coralCheckLocalMap(fileOpen,saveName,coralName,sectionName,ct,row,col)
        catch openingProblem
            if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
                delete(dispVid)
                delete(lblVideo)
            end
            recoverOpen(openingProblem)
            return
        end

        % Choose core filter, which is based on the genus
        chooseCoreFilter

        % turn off loading bar once all image data in Matlab
        set(ha3,'Visible','off')
        delete(p1)
        delete(ha3)
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            delete(dispVid)
            delete(lblVideo)
        end

        % launch the main GUI for interacting with the scan
        areDataUnlocked = 1;
        core_run
    end


% Option to open user choice of existing CT scan

% create button for this
openChooseIn = coralUi(@uicontrol,figscale,[16 860 660 208 60],UserFig,'Style','pushbutton',...
    'String',{'Open saved scan'},'Visible','off',...
    'Position',figscale*[860,660,160,60],'Units','normalized','BackgroundColor',[255, 224, 153]./255,'FontSize',fsize1,'FontName','Arial','Callback',@openChoose);

% Function to import the last scan that's in the 'dicoms' folder
    function openChoose(src,event)
        scanRoot=uigetdir;
        if ~isequal(scanRoot,0), openLocalScan(scanRoot), end
    end

    function ensureScanAxes()
        if isempty(ha3) || ~isgraphics(ha3)
            ha3=uiaxes(UserFig,'Units','Pixels','Position',[figscale*200,figscale*160,500,figscale*50],'Units','normalized');
        end
        set(ha3,'Visible','on')
    end

    function recoverOpen(fault)
        zipStatusLabel=[];
        view_only=0;
        if ~isgraphics(UserFig), return, end
        if ~isempty(ha3) && isgraphics(ha3), delete(ha3), end
        if isgraphics(h_map_cover), delete(h_map_cover), end
        resetAxes()
        latestMap1='World';
        latestMap2=[];
        mainMenu()
        reportScanError(fault)
    end

% Create custom pointer for clicking mode
band_pointer = NaN(16);
% this is 15x15:
% pointer_row = [1,1,1,1,1,2,2,3,4,5,6,7,8,9,10,11,12,13,14,14,15,15,15,15,15,14,14,13,12,11,10,9,8,7,6,5,4,3,2,2];
% pointer_col = [6,7,8,9,10,11,12,13,14,14,15,15,15,15,15,14,14,13,12,11,10,9,8,7,6,5,4,3,2,2,1,1,1,1,1,2,2,3,4,5];
% band_pointer_hotspot = [8,8];

% this is 9x9:
pointer_row = [1,1,1,1,1,2,3,4,5,6,7,8,9,9,9,9,9,8,7,6,5,4,3,2];
pointer_col = [3,4,5,6,7,8,9,9,9,9,9,8,7,6,5,4,3,2,1,1,1,1,1,2];
band_pointer_hotspot = [4,6];

for ii = 1:length(pointer_row)
    band_pointer(pointer_row(ii),pointer_col(ii)) = 2;
end

% Create drop-down menu to select region
regionIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','popupmenu',...
    'Position',figscale*[720,570,250,35],'Units','normalized',...
    'String',[{'Select region...'};regionList(:)],'Value',1,'UserData',1,'Visible','off',...
    'Interruptible','off','Callback',@chosenRegion);

%puts text on telling you to select your region
htextRegion = coralUi(@uicontrol,figscale,[13 720 610 250 25],UserFig,'Style','text','String','Select a Region:','Visible','off',...
    'Position',figscale*[765,610,160,25],'Units','normalized','BackgroundColor','none','ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial');

% initialize core menu
coreIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','popupmenu',...
    'Position',figscale*[720,405,250,30],'Units','normalized',...
    'String',' ',...
    'Interruptible','off','Callback',@chosenCore,'Visible','off');

% initialize subregion menu
subRegionIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','popupmenu',...
    'Position',figscale*[720,490,250,30],'Units','normalized',...
    'String',' ','Visible','off',...
    'Interruptible','off','Callback',@chosenSubRegion);

% Reuse this control when the selected core or mode changes.
sectionIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','popupmenu',...
    'Position',figscale*[720,320,250,30],'Units','normalized',...
    'String','Select section...','Visible','off','Interruptible','off','Callback',@chosenSection);

% Function to store user's chosen region and then open appropriate
% subregions
    function chosenRegion(src,event)
        regionChoice = coralActionIndex(src);
        if regionChoice == 0, return, end
        resetViewSelection(1)

        currentRegion = regionList(regionChoice);

        % search the master directory for matches to chosen region
        theseSubRegions = find(strcmp(coralDir.textdata(2:end,3),currentRegion));

        % find unique list of subregions in this region
        currentSubRegions = unique(coralDir.textdata(theseSubRegions+1,4));

        % If we have more than 1 subregion, create dropdown menu to select
        % the subregion
        if length(currentSubRegions) > 1

            coralShowActions(subRegionIn,'Select subregion...',currentSubRegions,false)
            set(htextsubRegion,'Visible','on')

            updateMap

        else % Not multiple subregions, no need to display subregion menu
            % Find cores in this region:
            theseCores = find(strcmp(coralDir.textdata(2:end,3),currentRegion));
            areDataUnlocked=[];

            % Store unique list of the cores:
            currentCores = unique(coralDir.textdata(theseCores+1,1));

            % Update dropdown menu to select core in this region:
            coralShowActions(coreIn,'Select core...',currentCores,dataMode == 1)
            set(htextCore,'Visible','on')
            updateMap

        end
    end

%display subregion text on figure

htextsubRegion = coralUi(@uicontrol,figscale,[13 720 525 250 25],UserFig,'Style','text','String','Select a Subregion:',...
    'Position',figscale*[765,525,160,25],'Units','normalized','BackgroundColor','none',...
    'ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Visible','off');

% desplay "select a core" text in figure
htextCore = coralUi(@uicontrol,figscale,[13 720 440 250 25],UserFig,'Style','text','String','Select a Core:',...
    'Position',figscale*[765,440,160,25],'Units','normalized','BackgroundColor','none',...
    'ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Visible','off');

%desplay 'select a section' in figure
htextSection = coralUi(@uicontrol,figscale,[13 720 355 250 25],UserFig,'Style','text','String','Select a Section:',...
    'Position',figscale*[765,355,160,25],'Units','normalized','BackgroundColor','none',...
    'ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Visible','off');

htextLocked = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',' ',...
    'Position',figscale*[720,265,250,50],'Units','normalized','BackgroundColor','none',...
    'ForegroundColor',[0,0,0],'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Visible','off');

% display 'select a band map'
htextBands = coralUi(@uicontrol,figscale,[13 720 280 250 25],UserFig,'Style','text','String','Growth data:',...
    'Position',figscale*[765,280,160,25],'Units','normalized','BackgroundColor','none',...
    'ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Visible','off');

% create label for no existing bands
htextNoBands = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','No processed maps for this scan',...
    'Position',figscale*[730,250,230,25],'Units','normalized',...
    'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Visible','off');

% create label for locked bands
htextBandsLocked = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Data are locked for this core',...
    'Position',figscale*[740,250,210,25],'Units','normalized',...
    'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Visible','off');

% Function to store user's chosen subregion and then open appropriate
% cores
    function chosenSubRegion(src,event)
        subRegionNum = coralActionIndex(src);
        if subRegionNum == 0, return, end
        resetViewSelection(2)

        subRegionName = currentSubRegions(subRegionNum); % text of subregion
        currentSubRegion = subRegionName;%subRegionName{1};

        % Find cores that belong in this subregion
        theseCores=find(strcmp(coralDir.textdata(2:end,3),currentRegion) & ...
            strcmp(coralDir.textdata(2:end,4),subRegionName));
        areDataUnlocked=[];

        % get unique list of cores
        currentCores = unique(coralDir.textdata(theseCores+1,1));

        % Update dropdown menu to select core in this region:

        updateMap

        coralShowActions(coreIn,'Select core...',currentCores,dataMode == 1)
        set(htextCore,'Visible','on')
    end

dirOut = [];

bandsMapsIn = coralUi(@uicontrol,figscale,[14 720 245 250 30],UserFig,'Style','popupmenu',...
    'Position',figscale*[720,250,250,25],'Units','normalized',...
    'String',' ','Visible','off',...
    'Interruptible','off','Callback',@chosenBands);

%preview_printed = 0; % toggle if we have a file size displayed

fileSizePreview = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',' ','Visible','off',...
    'Position',figscale*[680,20,150,25],'Units','normalized','BackgroundColor','none','ForegroundColor',themeColor3,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial');


downloadAllCoresToggle = 0;
areDataUnlocked = [];
% Function to interpret user's core selection
    function chosenCore(src,event)
        coralNum = coralActionIndex(src);
        if coralNum == 0, return, end
        resetViewSelection(3)

        % The bulk row is an action. Never interpret its label as a scan.
        if dataMode == 1 && coralNum == 1
            downloadAllCoresToggle = 1;
            set(downloadDataIn,'Visible','on')
            return
        end
        coralName = currentCores{coralNum - (dataMode == 1)};

        % search for sections within this core (first column of directory)
        theseSections=scopedRows(coralName);

        % Determine whether there are multiple sections or not
        if length(theseSections) == 1 % not multiple sections
            sectionName=coralDir.textdata{theseSections+1,2};
            configureScanSelection(theseSections)

        elseif length(theseSections) > 1 % multiple sections exist
            % Get unique list of sections
            
            currentSections = unique(coralDir.textdata(theseSections+1,2));

            % An unnamed section is real data. Change only the displayed label.
            sectionLabels = currentSections(:);
            sectionLabels(cellfun('isempty',sectionLabels)) = {'(unnamed section)'};
            coralShowActions(sectionIn,'Select section...',sectionLabels,dataMode == 1)
            set(htextSection,'Visible','on')
            set(startIn,'Visible','off')
            set(htextLocked,'Visible','off')
        end

        choosingCore = 1;
        updateMap
        choosingCore = 0;

    end

    function downloadAllCoresDataInRegion
        for item=1:numel(currentCores)
            downloadRows(scopedRows(currentCores{item}))
        end
    end

    function downloadAllSectionsDataInCore
        downloadRows(scopedRows(coralName))
    end

    function downloadRows(scanRows)
        for number=scanRows(:)'
            if loginSuccess && canViewSection(coralDir,number,saveFileName,admin)
                transferGrowth(coralDir.textdata{number+1,1},coralDir.textdata{number+1,2},'')
            end
        end
    end

    function downloadAllDataInACore
        transferGrowth(coralName,sectionName,'')
    end

currentZip = [];
zipStatusLabel = [];
zipStarted = [];

    function showDownloadStage(message)
        if ~isempty(zipStatusLabel) && isgraphics(zipStatusLabel)
            set(zipStatusLabel,'Visible','on','String',message)
            drawnow limitrate nocallbacks
        end
    end

    function getScanArchive(server,destination)
        currentZip = coralGetZip(server,destination,@showDownloadStage);
    end

    function extractScanArchive(archive,destination)
        showDownloadStage('Extracting the CT archive...')
        unpackStart = tic;
        unzip(archive,destination);
        if ~isempty(currentZip), currentZip.unzip = toc(unpackStart); end
        showDownloadStage('Loading scan metadata and saved annotations...')
    end

    function finishScanTiming(decodeSeconds)
        if isempty(currentZip), return, end
        currentZip.decode = decodeSeconds;
        currentZip.elapsed = toc(zipStarted);
        fprintf('CoralCT scan timing\n%s\n',coralZipSummary(currentZip))
    end

% Function to interpret user's band-map selection
chosenBandsName = [];
downloadAllBandsToggle = 0;
    function chosenBands(src,event)
        if ~validViewSelection(), return, end
        downloadAllBandsToggle = bandsMapsIn.Value == 1;
        if downloadAllBandsToggle
            chosenBandsName = [];
        else
            chosenBandsName = dirOut{bandsMapsIn.Value-1};
        end
        set(downloadDataIn,'Visible','on')
    end

sectionName = ''; % default
downloadAllSectionsToggle = 0;

% Function to interpret user's choice of section
    function chosenSection(src,event)
        sectionNum = coralActionIndex(src);
        if sectionNum == 0, return, end
        resetViewSelection(4)

        if dataMode == 1 && sectionNum == 1
            % A bulk download is not a concrete section to view.
            sectionName = '';
            accessible=scopedRows(coralName);
            if loginSuccess && any(arrayfun(@(k) canViewSection(coralDir,k,saveFileName,admin),accessible))
                downloadAllSectionsToggle = 1;
                set(downloadDataIn,'Visible','on')
            else
                set(htextBandsLocked,'Visible','on')
            end
            return
        end
        sectionName = currentSections{sectionNum - (dataMode == 1)};

        thisSection=scopedRows(coralName);
        thisSection=thisSection(strcmp(coralDir.textdata(thisSection+1,2),sectionName));
        configureScanSelection(thisSection)
    end

    function matches=scopedRows(scanId)
        matches=find(strcmp(coralDir.textdata(2:end,1),scanId));
        if ~isempty(currentRegion)
            matches=matches(strcmp(coralDir.textdata(matches+1,3),currentRegion));
            if ~isempty(currentSubRegion) && ~isequal(currentSubRegion,{' '})
                matches=matches(strcmp(coralDir.textdata(matches+1,4),currentSubRegion));
            end
        end
    end

    function configureScanSelection(idx)
        if ~loginSuccess || ~canViewSection(coralDir,idx,saveFileName,admin) || ...
                nnz(strcmp(coralDir.textdata(2:end,1),coralName) & ...
                    strcmp(coralDir.textdata(2:end,2),sectionName))~=1
            if dataMode==1
                set(htextBandsLocked,'Visible','on')
            else
                set(htextLocked,'Visible','on','String','This section is locked or ambiguous.')
            end
            return
        end
        areDataUnlocked=1;
        ct=coralDir.data(idx,12);
        selectedScan=struct('core',coralName,'section',sectionName,'login',saveFileName,'idx',idx);
        fileOpen=coralScanFolder(selpath,coralName,sectionName,ct,saveCTdata,dataMode);
        set(previewIn,'String',{'Preview Core'},'Visible','on')
        preview_failed=0;
        if dataMode==1
            prepareCoreView(idx)
        else
            if ct, labelOpen='Open CT scan'; else, labelOpen='Open 2D X-ray'; end
            set(startIn,'Visible','on','String',labelOpen)
            set(fileSizePreview,'String',sprintf('File Size: %i MB',coralDir.data(idx,8)),'Visible','on')
        end
    end

    function ok=validScanSelection()
        ok=loginSuccess && ~isempty(selectedScan) && ...
            strcmp(selectedScan.login,saveFileName) && strcmp(selectedScan.core,coralName) && ...
            strcmp(selectedScan.section,sectionName) && ...
            canViewSection(coralDir,selectedScan.idx,saveFileName,admin);
        if ok
            matches=scopedRows(coralName);
            ok=any(matches==selectedScan.idx) && ...
                strcmp(coralDir.textdata{selectedScan.idx+1,2},sectionName);
        end

    end

% Create "Preview" button to show quick image of core
previewIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Preview Core'},'Visible','off',...
    'Position',figscale*[720,180,250,50],'Units','normalized','BackgroundColor',[253, 138, 49]./255,'ForegroundColor',[0,0,0],'FontSize',fsize1,'FontName','Arial','Interruptible','off','Callback',@preview_fun);

% initialize the preview axis;
h_map_cover = uiaxes(UserFig,'Units','Pixels','Position',figscale*[30 40 540 690],'Color',themeColor2,'Visible','off','Units','normalized');
h_map_cover.InteractionOptions.DatatipsSupported = 'off';
h_map_cover.InteractionOptions.ZoomSupported = "off";
h_map_cover.InteractionOptions.PanSupported = "off";
h_map_cover.Toolbar.Visible = 'off';
set(h_map_cover,'Xlim',[0,1],'YLim',[0,1],'XTick',[],'YTick',[],'xcolor',themeColor2,'ycolor',themeColor2)
patch(h_map_cover,[0,1],[0,1],themeColor2,'EdgeColor','none')
h_preview = uiaxes(UserFig,'Units','Pixels','Position',figscale*[30 40 540 640],'Color',themeColor2,'Visible','off','Units','normalized');
h_preview.InteractionOptions.DatatipsSupported = 'off';
h_preview.InteractionOptions.ZoomSupported = "off";
h_preview.InteractionOptions.PanSupported = "off";
h_preview.Toolbar.Visible = 'off';
p_preview = [];
preview_exists = 0;
preview_failed = 0;
screenshot_failed = 0;
viewScreenshotsIn = [];

    function preview_fun(src,event)
        if ~validScanSelection() || (dataMode==1 && ~validViewSelection()), return, end
        try
            requireScanAccess(coralName,sectionName);
        catch checkProblem
            reportScanError(checkProblem)
            return
        end

        if preview_failed == 0
            try mget(cache1,strcat('preview_images/',coralName,'_',sectionName,'.png'),fullfile(selpath,'my_corals'));

                set(h_map_cover,'Visible','on');
                patch(h_map_cover,[0,1],[0,1],themeColor2,'EdgeColor','none')


                preview_img = imread(fullfile(selpath,'my_corals','preview_images',strcat(coralName,'_',sectionName,'.png')));
                set(UserFig,'CurrentAxes',h_preview)
                set(h_preview,'Visible','on')
                p_preview = imagesc(preview_img);
                preview_exists = 1;
                %set(h_preview,'PlotBoxAspectRatio',[1 1 1])
                set(h_preview,'DataAspectRatio',[1 1 1])
                set(h_preview,'XTick',[],'YTick',[],'XLim',[0 length(preview_img(1,:,1))])

            catch

                try viewScreenshots
                catch
                    set(previewIn,'String',{'no preview';'available'})
                    preview_failed = 1;
                end
                if screenshot_failed == 1
                    set(previewIn,'String',{'no preview';'available'})
                    preview_failed = 1;
                end
            end
        end

    end

    function viewScreenshots(~,~)
        screenshot_failed = 1;
        imageCore = coralName;
        imagePart = sectionName;
        imageAccount = saveFileName;
        imageButton = viewScreenshotsIn;
        sshotFig2 = [];
        try
            if ~isempty(imageButton) && isgraphics(imageButton)
                set(imageButton,'Enable','off')
            end
            imageRow = requireScanAccess(imageCore,imagePart);
            imageConn = coralSectionNet(coralDir,imageRow);
            releaseImageConn = onCleanup(@()coralCloseRemote(imageConn));
            imagesHere = dir(imageConn);
            [namesHere,~] = coralSnapNames({imagesHere.name});
            if isempty(namesHere)
                error('CoralCT:NoImages','No screenshots are available for this section.')
            end
            localShots = tempname;
            mkdir(localShots);
            releaseImageFolder = onCleanup(@()coralRemoveDraft(localShots));
            loadedShots = cell(size(namesHere));
            for snapNo = 1:numel(namesHere)
                mget(imageConn,namesHere{snapNo},localShots)
                loadedShots{snapNo} = imread(fullfile(localShots,namesHere{snapNo}));
            end
            if ~strcmp(imageCore,coralName) || ~strcmp(imagePart,sectionName) || ~strcmp(imageAccount,saveFileName)
                error('CoralCT:ChangedCore','Reopen screenshots for the current section.')
            end
            sshotFig2 = uifigure('Visible','off','Position',[(this_screen(3)-1112*figscale)/4,...
                (this_screen(4)-800*figscale)/2,800*figscale,800*figscale],'Color','k','CloseRequestFcn',@closeSnap2);
            actionRowsSnap = 1;
            sha0 = uiaxes(sshotFig2,'units','normalized','Position',[0 0 1 1]);
            set(sha0,'Color','k','xcolor','k','ycolor','k','XTick',[],'YTick',[])
            latestImg = imagesc(sha0,loadedShots{actionRowsSnap});
            closeSnapIn2 = coralUi(@uicontrol,figscale,12,sshotFig2,'Style','pushbutton',...
                'String',{'Close window'},'Visible','on',...
                'Position',figscale*[10,765,130,24],'Units','normalized','BackgroundColor',[245, 100, 41]./255,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@closeSnap2);
            nextSnapIn = coralUi(@uicontrol,figscale,15,sshotFig2,'Style','pushbutton',...
                'String',{'Next'},'Visible','on',...
                'Units','normalized','Position',[0.8,0.5,0.1,0.05],'BackgroundColor',[1 0.65 0],'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@nextSnap);

            set(sshotFig2,'Visible','on')
            screenshot_failed = 0;

            %set(viewScreenshotsIn,'Enable','off')
        catch snapFailure
            closeSnap2([],[])
            if nargin>0, reportScanError(snapFailure), end
        end
        function closeSnap2(~,~)
            if ~isempty(sshotFig2) && isgraphics(sshotFig2), delete(sshotFig2), end
            if ~isempty(imageButton) && isgraphics(imageButton)
                set(imageButton,'Enable','on')
            end
        end
        function nextSnap(~,~)
            if ~strcmp(imageCore,coralName) || ~strcmp(imagePart,sectionName) || ~strcmp(imageAccount,saveFileName)
                closeSnap2([],[])
                return
            end
            actionRowsSnap = mod(actionRowsSnap,numel(loadedShots))+1;
            latestImg.CData = loadedShots{actionRowsSnap};
        end
    end

% In Access data, open the image independently of the growth download menu.
view3DBandsIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'View core'},'Visible','off','BusyAction','cancel', ...
    'Position',figscale*[720,110,250,50],'Units','normalized','BackgroundColor',[0.61,0.86,0.57],'ForegroundColor',[0,0,0],'FontSize',fsize1,'FontName','Arial','Callback',@view3DBands);

view_only = 0;
viewCatalog = [];
selectedScan=[];

    function resetViewSelection(changed)
        % 0 = mode, 1 = region, 2 = subregion, 3 = core, 4 = section.
        % Keep the changed picker and its parents. Invalidate every child
        % before doing any potentially slow map or server work.
        selectedScan=[];
        viewCatalog=[];
        areDataUnlocked=[];
        fileOpen='';
        sectionName='';
        chosenBandsName=[];
        dirOut=[];
        downloadAllCoresToggle=0;
        downloadAllSectionsToggle=0;
        downloadAllBandsToggle=0;
        set([startIn view3DBandsIn downloadDataIn htextBands htextNoBands ...
            htextBandsLocked previewIn],'Visible','off')
        set([fileSizePreview htextLocked],'Visible','off','String',' ')
        set(bandsMapsIn,'Visible','off','Value',1,'UserData',1,'String',' ')
        set(previewIn,'String',{'Preview Core'})
        if changed<4
            currentSections={};
            coralName='';
            set(sectionIn,'Visible','off','Value',1,'UserData',1,'String','Select section...')
            set(htextSection,'Visible','off')
            if ~isempty(displayCoreMarker)
                delete(displayCoreMarker(isgraphics(displayCoreMarker)))
                displayCoreMarker=[];
            end
            if ~isempty(pCore)
                delete(pCore(isgraphics(pCore)))
                pCore=[];
            end
        end
        if changed<3
            currentCores={};
            currentSubRegion={' '};
            subRegionName=[];
            set(coreIn,'Visible','off','Value',1,'UserData',1,'String','Select core...')
            set(htextCore,'Visible','off')
        end
        if changed<2
            currentSubRegions={};
            currentRegion=[];
            set(subRegionIn,'Visible','off','Value',1,'UserData',1,'String','Select subregion...')
            set(htextsubRegion,'Visible','off')
        end
        if changed==0
            set(regionIn,'Value',1,'UserData',1)
        end
        % Hiding an axes alone can leave the image visible over the map.
        if ~isempty(p_preview) && isgraphics(p_preview), delete(p_preview), end
        p_preview=[];
        preview_exists=0;
        preview_failed=0;
        screenshot_failed=0;
        if isgraphics(h_preview), set(h_preview,'Visible','off'), end
        if isgraphics(h_map_cover), set(h_map_cover,'Visible','off'), end
        drawnow nocallbacks
    end

    function txtRow=requireScanAccess(scanId,partId)
        if ~loginSuccess || ~canViewSection(coralDir, ...
                coralDirectoryRow(coralDir,scanId,partId,true)-1,saveFileName,admin)
            error('CoralCT:Access','You do not have permission to open this scan section.')
        end
        signedInAs=saveFileName;
        for retryNumber=1:2
            scratch=newLoginStage(tempdir);
            releaseScratch=onCleanup(@() removeLoginStage(scratch));
            try
                if isempty(cache1)
                    cache1=sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
                    cd(cache1,'coralct/CoralCache')
                end
                liveCatalog=fetchLoginCatalog(scratch);
                break
            catch
                forgetLoginConnection()
                if retryNumber==2
                    error('CoralCT:Access','Could not verify current permissions with CoralCache. Reconnect and try again.')
                end
            end
        end
        if ~loginSuccess || ~strcmp(signedInAs,saveFileName)
            error('CoralCT:Access','The signed-in account changed. Select the scan again.')
        end
        txtRow=coralCheckCurrent(coralDir,liveCatalog,scanId,partId,signedInAs,admin);
        coralScanRemote(coralDir,txtRow);
    end

    function reportScanError(fault)
        if ~isgraphics(UserFig), return, end
        if startsWith(fault.identifier,'CoralCT:')
            problemText=fault.message;
        else
            problemText='Check your connection, the scan folder and available disk space. You can try again.';
        end
        uialert(UserFig,problemText,'CoralCT scan')
    end

    function prepareCoreView(idx)
        % Only look up maps after authorizing the specific core/section.
        if ~loginSuccess || ~canViewSection(coralDir,idx,saveFileName,admin)
            set(previewIn,'Visible','off')
            set(htextBandsLocked,'Visible','on')
            return
        end
        try
            [dirOut,listing] = findBandFiles(coralName,sectionName);
        catch checkProblem
            set(previewIn,'Visible','off')
            reportScanError(checkProblem)
            return
        end
        if listing.index ~= idx, return, end
        viewCatalog = listing;
        viewCatalog.login = saveFileName;
        set(view3DBandsIn,'Visible','on')
        if isempty(listing.labels)
            set(htextNoBands,'Visible','on')
        elseif ~isempty(dirOut)
            set(bandsMapsIn,'Value',1,'String',[{'Download all'};dirOut(:)],'Visible','on')
            set(htextBands,'Visible','on')
            downloadAllBandsToggle = 1;
            set(downloadDataIn,'Visible','on')
        end
    end

    function ok = validViewSelection()
        ok = dataMode == 1 && validScanSelection() && ~isempty(viewCatalog) && ...
            strcmp(viewCatalog.login,saveFileName) && strcmp(viewCatalog.core,coralName) && ...
            strcmp(viewCatalog.section,sectionName) && viewCatalog.index==selectedScan.idx;
    end

    function view3DBands(~,~)
        if ~validViewSelection() || view_only, return, end
        set([mainMenuIn htextBands htextNoBands bandsMapsIn view3DBandsIn downloadDataIn],'Visible','off')
        % Keep the signed-in identity intact. The selected observer is never
        % assigned to saveFileName, even while retrieving the map.
        view_only = 1;
        try
            start_fun()
        catch viewError
            view_only = 0;
            rethrow(viewError)
        end
        view_only = 0;
    end

    function map = fetchObserverMap(listing,choice,geometry)
        % The exact server, path and filenames came from the authorized listing.
        % Never open a user's local work in progress or a stale downloaded MAT.
        if ~strcmp(listing.login,saveFileName) || ...
                requireScanAccess(listing.core,listing.section)~=listing.index+1
            error('CoralCT:Access','Select this scan again.')
        end
        filename = listing.files{choice};
        connection=connectScan(listing.server);
        closeMapConnection = onCleanup(@() close(connection));
        cd(connection,listing.folder)
        staging = tempname;
        mkdir(staging)
        removeTemporaryMap = onCleanup(@() rmdir(staging,'s'));
        mget(connection,filename,staging);
        map = readObserverMap(fullfile(staging,filename),geometry);
    end


% Create "Download calcification data" button
downloadDataIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Download growth data'},'Visible','off',...
    'Position',figscale*[720,50,250,50],'Units','normalized','BackgroundColor',[0.61,0.86,0.57],'ForegroundColor',[0,0,0],'FontSize',fsize1,'FontName','Arial','Interruptible','off','Callback',@downloadData);

    function downloadData(src,event)
        if ~downloadAllCoresToggle && ~downloadAllSectionsToggle && ~validViewSelection()
            return
        end

        set(downloadDataIn,'Visible','off')
        lblDownloading = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Downloading data from server...','Position',figscale*[720,50,250,50],...
            'BackgroundColor',themeColor2,'FontSize',fsize1-4,'FontName','Arial','Units','normalized');
        drawnow nocallbacks
        try
        if downloadAllCoresToggle == 1
            downloadAllCoresDataInRegion
        elseif downloadAllSectionsToggle == 1
            downloadAllSectionsDataInCore
        elseif downloadAllBandsToggle == 1
            downloadAllDataInACore
        else
            getBandFile(coralName,sectionName,chosenBandsName);
        end
        catch transferProblem
            if isgraphics(lblDownloading), delete(lblDownloading), end
            if isgraphics(downloadDataIn), set(downloadDataIn,'Visible','on'), end
            reportScanError(transferProblem)
            return
        end
        if isgraphics(lblDownloading), delete(lblDownloading), end
        if isgraphics(downloadDataIn), set(downloadDataIn,'Visible','on'), end
    end

% Create "Go" button to begin download
startIn = coralUi(@uicontrol,figscale,[19 720 70 250 85],UserFig,'Style','pushbutton',...
    'String',{'Go!'},'Visible','off',...
    'Position',figscale*[720,70,250,100],'Units','normalized','BackgroundColor',[242, 79, 38]./256,'ForegroundColor',[0,0,0],'FontSize',fsize1,'FontName','Arial','Callback',@start_fun);

% Function to begin download
    function start_fun(src,event)
        if ~validScanSelection() || (dataMode==1 && (~view_only || ~validViewSelection())), return, end
        if dataMode==0, saveCTdata=double(saveDataIn.Value==2); end
        requestedCore=coralName;
        requestedPart=sectionName;
        requestedLogin=saveFileName;
        requestedFolder=coralScanFolder(selpath,requestedCore,requestedPart,ct,saveCTdata,view_only);
        dirRow=[];

        set(lblMapClick,'Visible','off')
        set(lblOpeningError,'Visible','off')
        set(startIn,'Visible','off')
        set(htextLocked,'Visible','off')
        lblDownloading = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Connecting to CoralCache...','Position',figscale*[125,110,650,35],...
            'BackgroundColor',themeColor2,'FontSize',max(10,fsize1-2),'FontName','Arial','Units','normalized');
        zipStatusLabel = lblDownloading;
        zipStarted = tic;
        currentZip = [];

        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            rng('shuffle')
            %
            rand_vid = round(rand(1)*(n_loading_vids-1))+1;
            dispVid = coralLoadingMovie(UserFig,resourceRoot,'core',rand_vid,figscale);
            lblVideo = coralUi(@uicontrol,min(1,figscale),12,UserFig,'Style','text','String',videoLabel(rand_vid),'Position',[figscale*200,figscale*216,500,max(16,figscale*27)],...
                'FontSize',fsize1-4,'FontName','Arial','Units','normalized','BackgroundColor','none');
        end

        drawnow nocallbacks

        % Turn visibility off for all the core-selection drop-down menus
        set(regionIn,'Visible','off')
        set(subRegionIn,'Visible','off')
        set(coreIn,'Visible','off')
        set(UserSetIn,'Visible','off')
        set(startIn,'Visible','off')
        set(htextLocked,'Visible','off')
        set(previewIn,'Visible','off')
        set(htextUser,'Visible','off')
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            set(userProfileIn,'Visible','off')
            set(coreDirIn,'Visible','off')
        end
        set(htextSave,'Visible','off')
        set(saveDataIn,'Visible','off')
        try
            set(sectionIn,'Visible','off')
        catch
        end
        set(openLastIn,'Visible','off')
        set(htextsubRegion,'Visible','off')
        set(htextCore,'Visible','off')
        set(htextSection,'Visible','off')
        set(htextRegion,'Visible','off')
        set(coreIn,'Visible','off')
        set(openChooseIn, 'Visible','off')
        set(fileSizePreview,'Visible','off')
        set(dataModeLabel,'Visible','off');
        set(getDataIn,'Visible','off')
        set(SubmitDataIn,'Visible','off')
        set(calibCurveIn,'Visible','off')
        set(htextLink4,'Visible','off')

        delete(h_map1)
        delete(h_map2)

        map_cover = patch(h_map_cover,[0,1],[0,1],themeColor2,'EdgeColor','none');
        set(h_preview,'Visible','off')
        delete(h_preview)
        if preview_exists == 1
            delete(p_preview);
            preview_exists = 0;
        end

        drawnow nocallbacks

        % store as text how we will name the output file, which is just the
        % user's initials followed by an underscore
        saveName = strcat(saveFileName,'_');

        % pass coral and section name to 'findCoral' function to launch
        % download from the server
        % A failure after a completed transfer (e.g. an extraction error)
        % should not trigger a second automatic download of the same ZIP.
        while true
            try
                if ~validScanSelection() || ~strcmp(requestedCore,coralName) || ...
                        ~strcmp(requestedPart,sectionName) || ~strcmp(requestedLogin,saveFileName)
                    error('CoralCT:Access','The selected section or user changed. Choose the scan again.')
                end
                scanStage=newLoginStage(fullfile(selpath,'my_corals'));
                cleanScanStage=onCleanup(@() removeLoginStage(scanStage));
                findCoral(requestedCore,requestedPart,scanStage);
                break
            catch failure
                clear cleanScanStage
                if any(strcmp(failure.identifier,{'CoralCT:Access','CoralCT:InvalidSection','CoralCT:InvalidMap','CoralCT:MapDownload'}))
                    reportScanError(failure)
                elseif (~isempty(currentZip) && currentZip.ready) || strcmp(failure.identifier,'CoralCT:ZipDestination')
                    coralTransferDialog('CoralCT scan','Could not prepare the local scan', ...
                        {'Check free space and folder permissions.', ...
                        'CoralCT stopped to avoid downloading the scan again.'},{'OK'},90);
                else
                    retry = coralTransferDialog('CoralCT download','The scan transfer failed', ...
                        {'Check your connection, then retry or return to the menu.'}, ...
                        {'Retry','Return to menu'},[90 150]);
                    if strcmp(retry,'Retry')
                        showDownloadStage('Retrying transfer...')
                        continue
                    end
                end
                set(lblDownloading,'Visible','off')
                if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
                    delete(dispVid)
                    delete(lblVideo)
                end
                zipStatusLabel=[];
                delete(h_map_cover)
                if ~isempty(ha3) && isgraphics(ha3), delete(ha3), end
                resetAxes()
                latestMap1='World';
                latestMap2=[];
                mainMenu()
                return
            end
        end
        if ct
            showDownloadStage('Reading DICOM slices...')
            decodeStart = tic;
        else
            set(lblDownloading,'Visible','off')
        end

        try
            ensureScanAxes()
            if ct, loadData, else, loadXray, end
            if ~view_only
                coralCheckLocalMap(fileOpen,saveName,requestedCore,requestedPart,ct,row,col)
                coralPromoteScan(scanStage,requestedFolder,saveCTdata,saveName,requestedCore,requestedPart,row,col)
                fileOpen=requestedFolder;
            end
            clear cleanScanStage
        catch openingProblem
            clear cleanScanStage
            set(lblDownloading,'Visible','off')
            if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
                delete(dispVid)
                delete(lblVideo)
            end
            recoverOpen(openingProblem)
            return
        end
        set(lblDownloading,'Visible','off')
        if ct, finishScanTiming(toc(decodeStart)), end
        zipStatusLabel = [];

        % Choose core filter, which is based on the genus
        chooseCoreFilter

        % turn off loading bar once all image data in Matlab
        set(ha3,'Visible','off')
        delete(ha3)
        delete(h_map_cover)
        delete(p1)
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            delete(dispVid)
            delete(lblVideo)
        end

        % launch the main GUI for interacting with the scan
        core_run
    end

% Button for accessing data:
getDataIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
    'String',{'Access data'},'Visible','off',...
    'Position',figscale*[680,660,160,60],'Units','normalized','BackgroundColor',[253, 138, 49]./255,'FontSize',fsize1,'FontName','Arial','Callback',@getData);

dataMode = 0;
dataModeLabel = coralUi(@uicontrol,figscale,16,UserFig,'Style','text',...
    'String',{'In data access mode'},'Visible','off',...
    'Position',figscale*[680,670,320,30],'Units','normalized','BackgroundColor',[1.00,0.81,0.58],'FontSize',fsize1,'FontName','Arial','Callback',@openLast);

% Get data menu
    function getData(src,event)

        dataMode = 1;
        resetViewSelection(0)
        set(mainMenuIn, 'Visible','on')
        set(openChooseIn, 'Visible','off')
        set(openLastIn, 'Visible','off')
        set(getDataIn, 'Visible','off')
        set(saveDataIn, 'Visible','off')
        set(htextUser, 'Visible','off')
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            set(userProfileIn,'Visible','off')
            set(coreDirIn,'Visible','off')
        end
        set(UserSetIn, 'Visible','off')
        set(htextSave, 'Visible','off')
        set(dataModeLabel, 'Visible','on')
        set(coreIn,'Visible','off')
        set(htextCore,'Visible','off')
        set(view3DBandsIn,'Visible','off') % allow user to preview core
        set(downloadDataIn,'Visible','off') % allow user to press "Go"
        set(previewIn,'Visible','off') % allow user to preview core
        set(fileSizePreview,'Visible','off')
        set(htextsubRegion,'Visible','off')
        set(htextSection,'Visible','off')
        set(subRegionIn,'Visible','off')
        set(SubmitDataIn,'Visible','off')
        set(calibCurveIn,'Visible','off')
        set(startIn,'Visible','off')
        set(htextLocked,'Visible','off')
        try
            set(sectionIn,'Visible','off')
        catch
        end

    end


% Build main GUI:

% turn ha3 on
ha3 = uiaxes(UserFig,'Units','Pixels','Position',[figscale*200,figscale*160,500,figscale*50],'Units','normalized','Visible','off');
ha3.InteractionOptions.DatatipsSupported = 'off';
ha3.InteractionOptions.ZoomSupported = "off";
ha3.InteractionOptions.PanSupported = "off";
ha3.Toolbar.Visible = 'off';
hold(ha3,'on')
set(ha3,'Xtick',[],'YTick',[],'XLim',[0 1],'YLim',[0 1])

p1 = [];
p_prop = [];

UserFig.Resize = 'off'; % prevent resizing

% Move the GUI to the center of the screen.
movegui(UserFig,'center')

% The shared Quit controls also serve the login screen and CT viewer.
coralBindMenu(UserFig,[openLastIn openChooseIn userProfileIn coreDirIn ...
    getDataIn SubmitDataIn calibCurveIn mainMenuIn startIn previewIn ...
    view3DBandsIn downloadDataIn], ...
    [saveDataIn regionIn subRegionIn coreIn sectionIn bandsMapsIn], ...
    [QuitIn QuitConfirmIn QuitCancelIn])

% Make the GUI visible.
UserFig.Visible = 'on';


% Function for interacting with scans:
    function core_run

        comparing = logical(view_only);
        observerView = [];
        if comparing
            viewerListing = viewCatalog;
            slab = 1; % X-rays have one plane
        end
        set(UserFig,'Color','k')
        bandFrame = [];
        viewText = '';
        slab = 1;
        qcTools = [];
        qcKey = [];
        qcLimits = coralQCLimits();
        geometry = struct('ct',ct,'rows',row,'cols',col,'layers',layers,'dx',hpxS,'dz',pxS);
        breaksBands = [];

        areWeEditing = 0; % toggle for whether an existing file for this core was found
        startingRotation = 0; % can use this to define initial rotation, just 0 for now...
        x_ang = 0; % this stores the rotation angle of the scan
        totBands = 0; % this stores total number of defined bands
        xIntersect = [];
        yIntersect = [];

        priorSources=[];
        mapMM=coralMapDefaults(gen); % per analysis, independent of h2 and h3
        % check if we find an existing, work-in-progress file for this core
        if strcmp(sectionName,'')
            name2search = strcat(saveName,coralName);
        else
            name2search = strcat(saveName,coralName,'_',sectionName);
        end
        if ~comparing && exist(fullfile(fileOpen,strcat(name2search,'.mat')),'file')
            mapFile = fullfile(fileOpen,[name2search '.mat']);
            settings = {'userBands','x_ang','contra','proj','thick','h3_width','h3_std','h3_defined','breaksBands'};
            if ct, settings{end+1}='coreMapFilter'; end
            present = intersect(settings,who('-file',mapFile));
            if ~ismember('userBands',present)
                error('CoralCT:InvalidMap','This analysis is missing userBands.')
            end
            loadedMap = load(mapFile,present{:});
            userBands = loadedMap.userBands;
            if ct, priorSources=coralReadSources(mapFile,layers); end
            if isfield(loadedMap,'x_ang'), x_ang = double(loadedMap.x_ang); end
            if isempty(x_ang), x_ang = 0; end
            if ~isscalar(x_ang) || ~isreal(x_ang) || ~isfinite(x_ang)
                error('CoralCT:InvalidMap','Invalid rotation in the saved band map.')
            end
            contra = [300 2300];
            proj = 'mean';
            thick = round(3/2/hpxS);
            if isfield(loadedMap,'contra'), contra = loadedMap.contra; end
            if isfield(loadedMap,'proj'), proj = loadedMap.proj; end
            if isfield(loadedMap,'thick'), thick = loadedMap.thick; end
            if isfield(loadedMap,'h3_width'), h3_width = loadedMap.h3_width; end
            if isfield(loadedMap,'h3_std'), h3_std = loadedMap.h3_std; end
            if isfield(loadedMap,'h3_defined'), h3_defined = loadedMap.h3_defined; end
            if isfield(loadedMap,'breaksBands'), breaksBands = loadedMap.breaksBands; end
            if ct
                [mapMM,invalidMapFilter]=coralMapRestore(loadedMap,gen,hpxS);
                if invalidMapFilter
                    warndlg('The saved mapping filter is invalid. CoralCT will use the genus preset. Check Preview core mapping before submitting.',...
                        'Core mapping');
                end
            end
            loadedMap = [];
            areWeEditing = 1;
        end

        % Read-only images remain in the private download stage owned by start_fun.

        % if unlocked set to -1, delete image data
        if (areDataUnlocked==-1||areDataUnlocked==3)
            if exist(fullfile(selpath,'my_corals','current_scan','Xray'),'dir')
                rmdir(fullfile(selpath,'my_corals','current_scan','Xray'),'s')
                mkdir(fullfile(selpath,'my_corals','current_scan','Xray'))
                delete(fullfile(selpath,'my_corals','current_scan','xray.tiff'))
            end
            if exist(fullfile(selpath,'my_corals','current_scan','dicoms'),'dir')
                rmdir(fullfile(selpath,'my_corals','current_scan','dicoms'),'s')
                mkdir(fullfile(selpath,'my_corals','current_scan','dicoms'))
                delete(fullfile(selpath,'my_corals','current_scan','dicoms.zip'))
            end
        end

        % initial setup before GUI
        j = 0; % counter for which band we're working on
        maxBands = 400; % initialized size of storage matrix, can adjust if needed
        if comparing, maxBands = 1; end % viewer stores sparse maps separately

        % If we aren't editing an existing file, initialize userBands to
        % store 3-D map of user's identified band locations
        if areWeEditing == 0
            if ct == 1
                userBands = zeros(row,col,maxBands); % matrix for storing band inputs
            else
                userBands = zeros(col,maxBands); % matrix for storing band inputs
            end
        end
        if ~comparing
            if areWeEditing, totBands = coreBandExtent(userBands,ct,0); end
            if ct
                extra=priorSources;
                priorSources=[];
                bandFrame = coralCapture(userBands,x_ang,extra);
                totBands = max([totBands;bandFrame.points(:,2)]);
                if x_ang~=0
                    [userBands,bandFrame] = coralRaster(bandFrame,0);
                    x_ang = 0;
                end
            end
        end
        haveLims = 0; % toggle for whether user has zoomed in on image
        [rowMesh ,colMesh] = meshgrid(1:row,1:col); % mesh for interpolating

        % Initialize some variables
        ldbDraw = zeros(layers,row);
        if ~areWeEditing
            contra = [300 2300];
            proj = 'mean';
            thick = round(3/2/hpxS);
        end
        if ~isscalar(thick) || ~isreal(thick) || ~isfinite(thick) || thick<0 || thick~=fix(thick)
            error('CoralCT:BadThickness','Invalid slab half-width in the saved map.')
        end
        % The span is the distance between the first and last sample centers.
        % A zero span displays one sample. Old maps store the integer radius.
        thick = double(thick);
        thick_mm = 2*thick*hpxS;
        spanLimit = max(10,thick_mm);
        x_ang_new = 0;
        circle_j = j;
        temp_bands = zeros(row,col);

        newRot = 0;
        if ct ~= 1
            thick_mm = 5;
        end

        if ct == 1
            % Find approximate location of core within the scan:

            % sample of core, just halfway down the scan
            samp = round(layers/2);

            % filter image to smooth pore spaces
            filteredXcore(:,:) = imfilter(X(:,:,samp), h2, 'replicate');

            % convert to binary image
            [r,c] = coralAxialBounds(filteredXcore);

            % determind outer bounds of core:
            [val,loc] = max(r);
            topMost = [c(loc),r(loc)];
            [val,loc] = min(r);
            bottomMost = [c(loc),r(loc)];
            [val,loc] = max(c);
            rightMost = [c(loc),r(loc)];
            [val,loc] = min(c);
            leftMost = [c(loc),r(loc)];

            % midpoint of the core in the scan
            center = [round((rightMost(1)+leftMost(1))/2),round((topMost(2)+bottomMost(2))/2)];

            % our starting point for a slice (i.e. slab) is just this middle
            % location
            slab = min(max(1,col-1),max(min(2,col),round(center(1))));

            % convert from pixels to distance using hpxS variable (which is
            % horizontal pixel spacing)
            slabPos = slab*hpxS;

        end

        % set up GUI

        % Initialize these labels:
        textClick = sprintf('Next band will be band %s',num2str(round(j+1)));
        lblClick = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',textClick,'Position',figscale*[20,680,305,25],...
            'BackgroundColor','none','FontSize',fsize1,'FontName','Arial','Units','normalized',...
            'ForegroundColor',themeColor1);
        lblCheck = coralUi(@uicontrol,figscale,15,UserFig,'Style','text','String','Return to band 1? Click above','Position',figscale*[250,680,500,25],'FontSize',fsize1+4,'FontName','Arial','Units','normalized');
        set(lblCheck,'Visible','off')
        lblLoading = coralUi(@uicontrol,figscale,16,UserFig,'Style','text','String','LOADING..','BackgroundColor','none',...
            'Position',figscale*[350,655,300,35],'FontSize',fsize1+4,'FontName','Arial','Units','normalized',...
            'ForegroundColor','w');
        set(lblLoading,'Visible','off')

        % Function for response to user's image brightness selection
        function brightness_Callback(source,eventdata)
            functionsOff
            currentC = get(ha,'CLim'); % get current contrast
            currentRange = max(currentC)-min(currentC); % current color range

            % the next two lines adjust the overall image color range based
            % on the new selection for brightness, such that the brightness
            % selection is the middle of the displayed color range
            contra(1) = -brightnessIn.Value-currentRange/2; % apply lower bound of contrast
            contra(2) = -brightnessIn.Value+currentRange/2; % apply upper bound of contrast

            set(ha,'CLim',contra); % set image color range
            if ct == 1
                set(ha2,'CLim',contra); % set image color range
            end
            set(lblBright,'String',strcat(num2str(round(-brightnessIn.Value)),' HU'))
            %delete(lblBright); % delete existing brightness label

            % Create new brightness label:
            % textBright = sprintf('%s HU',num2str(round(-brightnessIn.Value))); % CAN BE DELETED?
            %lblBright = uicontrol(UserFig,'Style','text','String',strcat(num2str(round(-brightnessIn.Value)),' HU'),...
            %    'Position',figscale*[850,590,83,25],'Units','normalized','BackgroundColor',themeColor1,'FontSize',fsize1,'FontName','Arial');
            functionsOn
        end

        % Create slider bar for adjusting image brightness
        %otsu_thresh = otsuthresh(filteredXcore(:)-min(filteredXcore(:)));
        %best_thresh = min(filteredXcore(:))-otsu_thresh*range(filteredXcore(:));
        %brightnessIn = uicontrol(UserFig,'Style','slider',...
        %    'Position',figscale*[725,560,265,25],'Units','normalized',...
        %    'Min', -2000,'Max', 1500,'Value', -median(contra),'Callback', @brightness_Callback);
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            brightnessIn = uislider(UserFig,'Position',figscale*[725,585,265,25],...
                'Limits',[-3000, 1500],'Value', -median(contra),...
                'FontColor',themeColor1,'MajorTicks',[],'MinorTicks',[],...
                'ValueChangedFcn', @brightness_Callback);
        else
            brightnessIn = uicontrol(UserFig,'Style','slider',...
                'Position',figscale*[725,565,265,25],'Units','normalized',...
                'Min', -2000,'Max', 1500,'Value', -median(contra),'Callback', @brightness_Callback);
        end

        % Label for current brightness setting
        lblBright = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',strcat(num2str(round(-brightnessIn.Value)),' HU'),...
            'Position',figscale*[850,595,83,23],'Units','normalized','ForegroundColor',themeColor1,...
            'BackGroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial');

        % Function for response to user's image contrast selection
        function contrast_Callback(source,eventdata)
            functionsOff
            currentC = get(ha,'CLim'); % get current contrast
            currentMean = mean(currentC); % middle of contrast range

            % next two lines set the upper and lower bounds for the
            % contrast based on mid-point of existing contrast (i.e. the
            % brightness) and the user's selection of contrast:
            contra(1) = currentMean+contrastIn.Value/2;
            contra(2) = currentMean-contrastIn.Value/2;

            set(ha,'CLim',contra);  % set image color range
            if ct == 1
                set(ha2,'CLim',contra);  % set image color range
            end
            set(lblContrast,'String',strcat(num2str(round(-contrastIn.Value)),' HU'))
            functionsOn
        end

        % Create slider bar for adjusting image contrast
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            try contrastIn = uislider(UserFig,'Position',figscale*[725,535,265,25],...
                'Limits',[-3000, -10],'Value', -range(contra),...
                'FontColor',themeColor1,'MajorTicks',[],'MinorTicks',[],...
                'ValueChangedFcn', @contrast_Callback);
            catch
                contrastIn = uislider(UserFig,'Position',figscale*[725,535,265,25],...
                'Limits',[-3000, -10],'Value', -2000,...
                'FontColor',themeColor1,'MajorTicks',[],'MinorTicks',[],...
                'ValueChangedFcn', @contrast_Callback);
            end
        else
            contrastIn = uicontrol(UserFig,'Style','slider',...
                'Position',figscale*[725,515,265,25],'Units','normalized',...
                'Min', -3000,'Max', -10,'Value', -range(contra),'Callback', @contrast_Callback);
        end


        % Label for current contrast setting
        lblContrast = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',strcat(num2str(round(-contrastIn.Value)),' HU'),...
            'Position',figscale*[850,545,83,23],'Units','normalized','ForegroundColor',themeColor1,...
            'BackGroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial');

        % Function for response to user's image contrast selection
        function thickness_Callback(source,eventdata)
            span = thickIn.Value;
            if ~isempty(thickSetIn.String)
                typed = str2double(thickSetIn.String);
                thickSetIn.String = '';
                if ~isscalar(typed) || ~isreal(typed) || ~isfinite(typed) || typed<0 || typed>spanLimit
                    return
                end
                span = typed;
            end
            functionsOff
            try
            thick = max(0,round(span/(2*hpxS)));
            thickIn.Value = min(spanLimit,2*thick*hpxS);
            set(lblThick,'String',sprintf('%.5g mm',2*thick*hpxS))

            if areWeSettingDefaults == 0
                if smoothedBandsDrawn == 0
                    drawAndLabelBands
                else
                    drawAndLabelSmoothedBands
                end
            end
            catch adjustFailure
                functionsOn
                rethrow(adjustFailure)
            end
            functionsOn
        end

        % Create slider bar for adjusting slice thickness
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')

            thickIn = uislider(UserFig,'Position',figscale*[725,473,265,25],...
                'Limits',[0 spanLimit],'Value', thick_mm,...
                'FontColor',themeColor1,'MajorTicks',1:10,'MinorTicks',[],...
                'ValueChangedFcn', @thickness_Callback);
        else
            thickIn = uicontrol(UserFig,'Style','slider',...
                'Position',figscale*[725,453,265,25],'Units','normalized',...
                'Min', 0,'Max', spanLimit,'Value', thick_mm,'Callback', @thickness_Callback);
        end

        thickSetIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','BackGroundColor',[0.7 0.7 0.7],'String','',...
            'Position',figscale*[950,484+3,40,23],'Units','normalized','FontName','Arial','Callback', @thickness_Callback);

        locSetIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','BackGroundColor',[0.7 0.7 0.7],'String','',...
            'Position',figscale*[950,396+3,40,23],'Units','normalized','FontName','Arial','Callback', @position_Callback);

        rotSetIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','Edit','BackGroundColor',[0.7 0.7 0.7],'String','',...
            'Position',figscale*[950,308+3,40,23],'Units','normalized','FontName','Arial','Callback', @rotation_Callback);

        % Label for current thickness setting
        lblThick = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',sprintf('%.5g mm',thick_mm),...
            'Position',figscale*[850,484,83,23],'Units','normalized','ForegroundColor',themeColor1,...
            'BackGroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial');

        % Function for response to user's image position selection
        function position_Callback(source,eventdata)
            location = positionIn.Value;
            if ~isempty(locSetIn.String)
                typed = str2double(locSetIn.String);
                locSetIn.String = '';
                if ~isscalar(typed) || ~isreal(typed) || ~isfinite(typed) || typed<posRange(1) || typed>posRange(2)
                    return
                end
                location = typed;
            end
            functionsOff
            try
            slab = min(max(1,col-1),max(min(2,col),round(location/hpxS)));
            slabPos = slab*hpxS;
            positionIn.Value = min(posRange(2),max(posRange(1),slabPos));
            set(lblPos,'String',sprintf('%.5g mm',slabPos))

            % update the image display
            if areWeSettingDefaults == 0
                if smoothedBandsDrawn == 0
                    drawAndLabelBands
                else
                    drawAndLabelSmoothedBands
                end
            end
            catch adjustFailure
                functionsOn
                rethrow(adjustFailure)
            end
            functionsOn
        end


        % Create slider bar for adjusting slice position
        if ct == 1
            posRange = [3+ceil(thick*hpxS/2),round(col*hpxS)-3-floor(thick*hpxS/2)];
            if posRange(2)<=posRange(1) || slabPos<posRange(1) || slabPos>posRange(2)
                posRange = [min(col,2)*hpxS max(col-1,3)*hpxS];
                if col<4, posRange = [hpxS max(2,col)*hpxS]; end
            end
            if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
                positionIn = uislider(UserFig,'Position',figscale*[725,385,265,25],...
                    'Limits',posRange,'Value',slabPos,'MinorTicks',[],...
                    'FontColor',themeColor1,'ValueChangedFcn',@position_Callback);
            else
                positionIn = uicontrol(UserFig,'Style','slider',...
                    'Position',figscale*[725,365,265,25],'Units','normalized',...
                'Min',posRange(1),'Max',posRange(2),'Value',slabPos,'Callback',@position_Callback);
            end
        else
            positionIn = uicontrol(UserFig,'Style','slider',...
                'Position',figscale*[725,380,265,25],'Units','normalized',...
                'Min', 1,'Max', 3,'Value', 2,'Callback', @position_Callback);
        end

        % Label for current position setting
        lblPos = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',sprintf('%.5g mm',positionIn.Value),...
            'Position',figscale*[850,396,83,23],'Units','normalized','ForegroundColor',themeColor1,...
            'BackGroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial');

        % Function for response to user's image rotation selection
        function rotation_Callback(source,eventdata)
            functionsOff
            requestDegrees = rotationIn.Value;
            if nargin>0 && isequal(source,rotSetIn)
                typedDegrees = str2double(rotSetIn.String);
                if isscalar(typedDegrees) && isreal(typedDegrees) && isfinite(typedDegrees) && typedDegrees>=0 && typedDegrees<=180
                    requestDegrees = typedDegrees;
                end
            end
            rotSetIn.String = '';
            rotationIn.Value = round(requestDegrees); % Snap only new views, never stored angles.
            set(lblRot,'String',strcat(num2str(round(rotationIn.Value)),[' ' char(176)]))

            newRot = 1; % toggle to identify that this is a new rotation
            newRotTotBands = totBands; % WHAT DOES THIS DO?

            xs = get(ha,'XLim'); % store current x limit of display
            ys = get(ha,'YLim'); % store current y limit of display
            haveLims = 1; % toggle to store that we've saved these

            % turn on label to show this is loading because it can take a
            % while
            set(lblLoading,'Visible','on')

            % short pause because this is needed to enable the visible on
            % to take effect
            pause(0.01)

            % X remains in scan coordinates. Each view uses one absolute rotation.
            x_ang_new = rotationIn.Value;
            if ~comparing
                [userBands,bandFrame] = coralRaster(bandFrame,x_ang_new);
            end

            % store our current rotation as 'x_ang'
            x_ang = x_ang_new;

            % display intersects of existing bands into this new view
            if smoothedBandsDrawn == 0
                drawAndLabelBands
            else
                drawAndLabelSmoothedBands
            end

            %haveLims = 0;

            % turn off 'Loading' label
            set(lblLoading,'Visible','off')

            functionsOn

        end


        % Create slider bar for adjusting slice rotation
        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            rotationIn = uislider(UserFig,'Position',figscale*[725,297,265,25],...
                'Limits',[0 180],'MajorTicks',coralDegreeTicks(figscale),'MinorTicks',[],...
                'Value', startingRotation,...
                'FontColor',themeColor1,...
                'ValueChangedFcn', @rotation_Callback);
        else
            rotationIn = uicontrol(UserFig,'Style','slider',...
                'Position',figscale*[725,277,265,25],'Units','normalized',...
                'Min', 0,'Max',180,'Value', startingRotation,'Callback', @rotation_Callback);
        end


        % Label for current rotation setting
        lblRot = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String',strcat(num2str(round(rotationIn.Value)),[' ' char(176)]),...
            'Position',figscale*[850,308,83,23],'Units','normalized','ForegroundColor',themeColor1,...
            'BackGroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial');


        % Function for response to user's image projection selection
        function projection_Callback(source,eventdata)
            str = source.String; % string of selection
            valProj = source.Value;
            switch str{valProj}
                case 'Mean'
                    proj = 'mean'; % mean of pixels
                case 'Min'
                    proj = 'min'; % min of pixels
                case 'Max'
                    proj = 'max'; % max of pixels
            end
            if smoothedBandsDrawn == 0
                drawAndLabelBands
            else
                drawAndLabelSmoothedBands
            end
        end

        if strcmp(proj,'mean')
            projInValue = 1;
        elseif strcmp(proj,'min')
            projInValue = 2;
        else
            projInValue = 3;
        end

        % Create drop-down menu for choosing image projection
        projIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','popupmenu',...
            'String',{'Mean','Min','Max'},'Value',projInValue,'Position',figscale*[850,628,150,30],...
            'Units','normalized','BackgroundColor',themeColor1,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@projection_Callback);

        % Print text for all of the slider bars:
        htext1 = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Projection:',...
            'Position',figscale*[725,628,120,23],'ForegroundColor',themeColor1,...
            'BackGroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Units','normalized');
        htext2 = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Brightness:',...
            'Position',figscale*[725,596,120,23],'ForegroundColor',themeColor1,...
            'BackGroundColor','none','Units','normalized','FontSize',fsize1-2+fsizeAdd,'FontName','Arial');
        htext3 = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Contrast:',...
            'Position',figscale*[725,546,120,23],'Units','normalized','ForegroundColor',themeColor1,...
            'BackGroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial');
        htext4 = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Slice Thickness:',...
            'Position',figscale*[725,484,120,23],'Units','normalized','ForegroundColor',themeColor1,...
            'BackGroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial');
        htext5 = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Slice Location:',...
            'Position',figscale*[725,396,120,23],'Units','normalized','ForegroundColor',themeColor1,...
            'BackGroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial');
        htext6 = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Slice Rotation:',...
            'Position',figscale*[725,308,120,23],'Units','normalized','ForegroundColor',themeColor1,...
            'BackGroundColor','none','FontSize',fsize1-2+fsizeAdd,'FontName','Arial');
        % Create option for jumping to a specific band

        % text to indicate this:
        htext7 = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Jump to band:',...
            'Position',figscale*[350,752,150,25],'Units','normalized','FontSize',fsize1-2+fsizeAdd,'ForegroundColor',[0.0, 0.59, 0.76],'BackgroundColor','none','FontName','Arial');

        % Create editing bar for user to type in number
        jumpSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit','BackGroundColor',[0.7 0.7 0.7],...
            'Position',figscale*[350,725,150,25],'Units','normalized','FontName','Arial','Callback', @jumpSet_Callback);

        % Create button for user to press to launch to jump to chosen band
        jumpIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton','String',{'Apply'},...
            'Position',figscale*[350,690,150,25],'Units','normalized','BackgroundColor',[0.0, 0.59, 0.76],'FontName','Arial','Callback', @jump_Callback);

        % Function for response to user's selection of band to jump to
        function jumpSet_Callback(source,eventdata)
            jump2band = str2double(jumpSetIn.String); % just store it here
        end

        % Function for response to user's choice to jump to a band
        function jump_Callback(source,eventdata)

            % set the band counter ('j') to the band before the selected
            % one because when user clicks "next band", then j is advanced
            % by 1

            jump2band = str2double(jumpSetIn.String);
            upperBand = size(userBands,2+ct)+1;
            if ~isscalar(jump2band) || ~isreal(jump2band) || ~isfinite(jump2band) || ...
                    jump2band~=fix(jump2band) || jump2band<1 || jump2band>upperBand
                set(lblClick,'String',sprintf('Enter band 1 to %d. Next band is %d.',upperBand,j+1))
                return
            end
            priorBand = j;
            disableAll
            try
                j = jump2band-1;
                set(lblClick,'String',sprintf('Next band will be band %d',j+1))
                set(lblDeleted,'Visible','off')
                if ct
                    if smoothedBandsDrawn, drawAndLabelSmoothedBands; else, drawAndLabelBands; end
                else
                    if smoothedBandsDrawn, drawAndLabelSmoothedBandsXray; else, drawAndLabelBandsXray; end
                end
            catch jumpFailure
                j = priorBand;
                set(lblClick,'String',sprintf('Next band will be band %d',j+1))
                set(lblLoading,'Visible','off')
                errordlg(jumpFailure.message,'Jump to band','modal')
            end
            enableAll
        end

        if ~ct
            set(thickSetIn,'Visible','off')
            set(locSetIn,'Visible','off')
            set(rotSetIn,'Visible','off')
            set(thickIn,'Visible','off')
            set(lblThick,'Visible','off')
            set(positionIn,'Visible','off')
            set(lblPos,'Visible','off')
            set(rotationIn,'Visible','off')
            set(lblRot,'Visible','off')
            set(projIn,'Visible','off')
            set(htext1,'Visible','off')
            set(htext4,'Visible','off')
            set(htext5,'Visible','off')
            set(htext6,'Visible','off')
        end


        % Create button for user to press to launch to jump to chosen band
        flipBandsIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton','String',{'flip bands'},'Visible','off',...
            'Position',figscale*[550,560,150,25],'Units','normalized','BackgroundColor',[0.58,0.97,0.82],'FontName','Arial','Callback', @flipBands_Callback);

        function flipBands_Callback(source,eventdata)
            userBands(userBands==0) = NaN;
            userBands = layers-userBands;
            userBands(isnan(userBands)) = 0;
            syncBandIndices('replace',0)
            if smoothedBandsDrawn == 0
                drawAndLabelBands
            else
                drawAndLabelSmoothedBands
            end
        end

        twistBandsIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton','String',{'rotate bands'},'Visible','off',...
            'Position',figscale*[550,500,150,25],'Units','normalized','BackgroundColor',[0.58,0.97,0.82],'FontName','Arial','Callback', @rotateBands_Callback);

        function rotateBands_Callback(source,eventdata)
            userBands = permute(userBands,[2,1,3]);
            syncBandIndices('replace',0)
            if smoothedBandsDrawn == 0
                drawAndLabelBands
            else
                drawAndLabelSmoothedBands
            end
        end

        swapBandsIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton','String',{'swap order'},'Visible','off',...
            'Position',figscale*[550,440,150,25],'Units','normalized','BackgroundColor',[0.58,0.97,0.82],'FontName','Arial','Callback', @swapBands_Callback);

        function swapBands_Callback(source,eventdata)
            if ~coreSlotChange('reverse',1), return, end
            if smoothedBandsDrawn == 0
                drawAndLabelBands
            else
                drawAndLabelSmoothedBands
            end
        end

        shiftBandsIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','edit','Visible','off',...
            'Position',figscale*[550,360,150,25],'Units','normalized','Callback', @shiftBands_Callback);

        shift_new = 0;
        function shiftBands_Callback(source,eventdata)
            % save previous rotation angle (currently in 'x_ang_new');
            shift_old = shift_new;

            % update 'x_ang_new' with user's selected rotation
            shift_new = str2num(shiftBandsIn.String);

            % calculate difference between previous and new rotation
            shift_dif = shift_new-shift_old;

            userBands(userBands>0) = userBands(userBands>0)+shift_dif;
            syncBandIndices('replace',0)

            if smoothedBandsDrawn == 0
                drawAndLabelBands
            else
                drawAndLabelSmoothedBands
            end
        end

        if previous_bands_fixing_mode == 1
            set(flipBandsIn,'Visible','on')
            set(swapBandsIn,'Visible','on')
            set(twistBandsIn,'Visible','on')
            set(shiftBandsIn,'Visible','on')
        end


        % Create option for erasing a specific band to redo it

        % text to indicate this:
        htext8 = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Redo band:',...
            'Position',figscale*[550,752,150,25],'Units','normalized',...
            'ForegroundColor',[0.15, 0.67, 0.82],...
            'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','BackGroundColor','none');

        % Create editing bar for user to type in number
        eraseSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit','BackGroundColor',[0.7 0.7 0.7],...
            'Position',figscale*[550,725,150,25],'Units','normalized','FontName','Arial','Callback', @eraseSet_Callback);

        % Initialize a label for this
        lblErased = coralUi(@uicontrol,figscale,15,UserFig,'Style','text','String',sprintf('Erased band %s',eraseSetIn.String),'Position',figscale*[600,680,300,35],'FontSize',fsize1+4,'FontName','Arial','Units','normalized');
        set(lblErased,'Visible','off')

        % Create button for user to press to launch to jump to chosen band
        eraseIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton','String',{'Apply'},...
            'Position',figscale*[550,690,150,25],'Units','normalized','BackgroundColor',[0.15, 0.67, 0.82],'FontName','Arial','Callback', @erase_Callback);

        %create option for deleting a band completely

        %text to indicate this:
        htext8b = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Delete band:',...
            'Position',figscale*[950,752,150,25],'Units','normalized','ForegroundColor',[0.46, 0.82, 0.93],...
            'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','BackgroundColor','none');

        % Create editing bar for user to type in number
        deleteSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit','BackGroundColor',[0.7 0.7 0.7],...
            'Position',figscale*[950,725,150,25],'Units','normalized','FontName','Arial','Callback', @deleteSet_Callback);

        % Initialize a label for this
        lblDeleted = coralUi(@uicontrol,figscale,15,UserFig,'Style','text','String',sprintf('Deleted band %s',deleteSetIn.String),'Position',figscale*[350,680,300,35],'FontSize',fsize1+4,'FontName','Arial','Units','normalized');
        set(lblDeleted,'Visible','off')

        % Create button for user to press to launch to jump to chosen band
        deleteIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton','String',{'Apply'},...
            'Position',figscale*[950,690,150,25],'Units','normalized','BackgroundColor',[0.46, 0.82, 0.93],'FontName','Arial','Callback', @delete_Callback);

        % Function for response to user's selection of band to erase and
        function eraseSet_Callback(source,eventdata)
            band2erase = str2double(eraseSetIn.String);
        end

        %Function for response to user's selection of band to delete
        function deleteSet_Callback(source,eventdata)
            band2delete = str2double(deleteSetIn.String);
        end

        function accepted = coreSlotChange(operation,slotNumber)
            accepted = false;
            if comparing, return, end
            try
                [userBands,breaksBands,totBands,accepted] = editCoreBand( ...
                    userBands,breaksBands,totBands,ct,operation,slotNumber);
            catch problem
                errordlg(problem.message,'Band edit','modal');
                return
            end
            if ~accepted, return, end
            switch operation
                case 'insert'
                    syncBandIndices('insert',slotNumber+1)
                case 'delete'
                    syncBandIndices('delete',slotNumber)
                case 'erase'
                    syncBandIndices('erase',slotNumber)
                case 'reverse'
                    syncBandIndices('reverse',totBands)
            end
        end

        % Function for response to user's choice to redo a band
        function erase_Callback(source,eventdata)

            band2erase = str2double(eraseSetIn.String);
            if ~coreSlotChange('erase',band2erase), return, end
            disableAll
            try

                    if length(xIntersect) >= band2erase
                        xIntersect(band2erase) = 0;
                        yIntersect(band2erase) = 0;
                    end

                    j = band2erase-1;

                    % update label that says what the next band will be
                    textClick = sprintf('Next band will be band %s',num2str(round(j+1)));
                    set(lblClick,'String',textClick)

                    % show a label that the band was deleted
                    delete(lblErased) % delete this label if it already exists

                    % display label confirming the band was deleted
                    lblErased = coralUi(@uicontrol,figscale,15,UserFig,'Style','text','String',sprintf('Erased band %s',eraseSetIn.String),'Position',figscale*[190,330,300,60],'BackgroundColor',[0.97,0.90,0.61],'FontWeight','bold','FontSize',fsize1+4,'FontName','Arial','Units','normalized');
                    set(lblErased,'Visible','on')

                    % update image display
                    if ct
                        if smoothedBandsDrawn == 0
                            drawAndLabelBands
                        else
                            drawAndLabelSmoothedBands
                        end
                    else
                        if smoothedBandsDrawn == 0
                            drawAndLabelBandsXray
                        else
                            drawAndLabelSmoothedBandsXray
                        end
                    end

                    set(lblClick,'String',sprintf('Erased band %d. Next band is %d.',band2erase,j+1))

                    set(lblErased,'Visible','off')
            catch problem
                enableAll
                rethrow(problem)
            end
            enableAll
        end

        % Function for response to user's choice to delete a band
        function delete_Callback(source,eventdata)

            band2delete = str2double(deleteSetIn.String);
            if ~coreSlotChange('delete',band2delete), return, end
            disableAll
            try
            j = min(totBands,max(0,j-double(j>=band2delete)));
            set(lblClick,'String',sprintf('Next band will be band %d',j+1))
                    % show a label that the band was deleted
                    delete(lblDeleted) % delete this label if it already exists

                    % display label confirming the band was deleted
                    lblDeleted = coralUi(@uicontrol,figscale,15,UserFig,'Style','text','String',sprintf('Removed band %s',deleteSetIn.String),'Position',figscale*[190,330,300,60],'BackgroundColor',[0.97,0.90,0.61],'FontWeight','bold','FontSize',fsize1+4,'FontName','Arial');
                    set(lblDeleted,'Visible','on')

                    % update image display
                    if ct
                        if smoothedBandsDrawn == 0
                            drawAndLabelBands
                        else
                            drawAndLabelSmoothedBands
                        end
                    else
                        if smoothedBandsDrawn == 0
                            drawAndLabelBandsXray
                        else
                            drawAndLabelSmoothedBandsXray
                        end
                    end

                    set(lblClick,'String',sprintf('Removed band %d. Next band is %d.',band2delete,j+1))

                    set(lblDeleted,'Visible','off')
            catch problem
                enableAll
                rethrow(problem)
            end
            enableAll

        end


        % Create option for inserting a specific band

        % text to indicate this:
        htext9 = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Insert band below:',...
            'Position',figscale*[750,752,150,25],'Units','normalized','ForegroundColor',[0.31, 0.74, 0.87],...
            'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','BackGroundColor','none'); 

        % Create editing bar for user to type in number
        insertSetIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','Edit','BackGroundColor',[0.7 0.7 0.7],...
            'Position',figscale*[750,725,150,25],'Units','normalized','FontName','Arial','Callback', @insertSet_Callback);

        % Create button for user to press to insert the specified band
        insertIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton','String',{'Apply'},...
            'Position',figscale*[750,690,150,25],'Units','normalized','BackgroundColor',[0.31, 0.74, 0.87],'FontName','Arial','Callback', @insert_Callback);

        % Function for response to user's selection of band to insert
        function insertSet_Callback(source,eventdata)
            insertThisBand = str2double(insertSetIn.String);
        end

        % Function for response to user's choice to insert a band
        function insert_Callback(source,eventdata)
            insertThisBand = str2double(insertSetIn.String);
            if ~coreSlotChange('insert',insertThisBand), return, end
            disableAll
            try

            % update j to the band we inserted, assuming user will want to
            % define it now
            j = insertThisBand;

            % update label that says what the next band will be
            textClick = sprintf('Next band will be band %s',num2str(round(j+1)));
            set(lblClick,'String',textClick)

            set(lblDeleted,'Visible','off')

            % coreSlotChange already advanced the slot count, including this blank slot.

            % update displayed image
            if ct
                if smoothedBandsDrawn == 0
                    drawAndLabelBands
                else
                    drawAndLabelSmoothedBands
                end
            else
                if smoothedBandsDrawn == 0
                    drawAndLabelBandsXray
                else
                    drawAndLabelSmoothedBandsXray
                end
            end
            catch problem
                enableAll
                rethrow(problem)
            end
            enableAll
        end


        % Create option for returning to default settings

        areWeSettingDefaults = 0;
        % create pushbutton to reset to defaults
        defaultIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
            'String',{'Restore defaults'},...
            'Position',figscale*[660,210,200,40],'Units','normalized','BackgroundColor',[1.00,0.81,0.58],'FontSize',fsize1,'FontName','Arial','Callback',@defaults_Callback);

        % Function to reset defaults
        function defaults_Callback(source,eventdata)
            functionsOff
            areWeSettingDefaults = 1;
            set(lblLoading,'Visible','on')
            brightnessIn.Value = -1300;
            brightness_Callback
            contrastIn.Value = -2000;
            contrast_Callback
            if ct == 1
                thickIn.Value = thick_mm;
                thickness_Callback
                positionIn.Value = slabPos;
                position_Callback
                rotationIn.Value = 0;
                rotation_Callback
            end
            set(lblLoading,'Visible','off')
            areWeSettingDefaults = 0;
            functionsOn
        end


        function adjustBreaks(source,eventdata)
            showCheckTools('off')

            set(editBreaksIn,'Visible','off')
            set(doneBreaksIn,'Visible','on')

            disableAll

            set(brightnessIn,'Visible','off')
            set(contrastIn,'Visible','off')
            set(thickSetIn,'Visible','off')
            set(locSetIn,'Visible','off')
            set(rotSetIn,'Visible','off')
            set(thickIn,'Visible','off')
            set(positionIn,'Visible','off')
            set(rotationIn,'Visible','off')
            set(htext1,'Visible','off')
            set(htext2,'Visible','off')
            set(htext3,'Visible','off')
            set(htext4,'Visible','off')
            set(htext5,'Visible','off')
            set(htext6,'Visible','off')
            set(lblBright,'Visible','off')
            set(lblContrast,'Visible','off')
            set(lblThick,'Visible','off')
            set(lblPos,'Visible','off')
            set(lblRot,'Visible','off')
            set(projIn,'Visible','off')

            set(breaksApplyIn,'Visible','on')
            set(breaksSetIn,'Visible','on')
            set(breaksIn,'Visible','on')
            set(breaksTextIn,'Visible','on')

            breaksList = {'';''};
            for ijj = 1:length(breaksBands)
                breaksList{ijj} = num2str(breaksBands(ijj));
            end
            breaksSetIn.String = '';
            breaksIn.Items = breaksList;

            pause(0.01)

        end

        function doneBreaks(source,eventdata)
            showCheckTools('on')

            set(editBreaksIn,'Visible','on')
            set(doneBreaksIn,'Visible','off')

            set(breaksApplyIn,'Visible','off')
            set(breaksSetIn,'Visible','off')
            set(breaksIn,'Visible','off')
            set(breaksTextIn,'Visible','off')

            set(brightnessIn,'Visible','on')
            set(contrastIn,'Visible','on')
            set(htext2,'Visible','on')
            set(htext3,'Visible','on')
            if ct == 1
                set(htext1,'Visible','on')
                set(htext4,'Visible','on')
                set(htext5,'Visible','on')
                set(htext6,'Visible','on')
                set(lblThick,'Visible','on')
                set(lblPos,'Visible','on')
                set(lblRot,'Visible','on')
                set(projIn,'Visible','on')
                set(thickIn,'Visible','on')
                set(positionIn,'Visible','on')
                set(rotationIn,'Visible','on')
                set(thickSetIn,'Visible','on')
                set(locSetIn,'Visible','on')
                set(rotSetIn,'Visible','on')
            end
            set(lblBright,'Visible','on')
            set(lblContrast,'Visible','on')

            enableAll

        end

        function breaksApply(source,eventdata)
            
            try
                entries = parseCoreBreaks(breaksSetIn.String);
                if isempty(entries)
                    revisedBreaks = [];
                else
                    revisedBreaks = setxor(breaksBands(:)',entries);
                end
                validateCoreBreaks(revisedBreaks,coreBandExtent(userBands,ct,totBands))
                breaksBands = revisedBreaks;
                breaksList = {'';''};
                for ijj = 1:length(breaksBands)
                    breaksList{ijj} = num2str(breaksBands(ijj));
                end
                breaksSetIn.String = '';
                breaksIn.Items = breaksList;
            catch problem
                errordlg(problem.message,'Core breaks','modal');
            end
        end

        % add to list of core breaks

        editBreaksIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
            'String',{'Edit core breaks'},...
            'Position',figscale*[840,49,120,24],'Units','normalized',...
            'BackgroundColor',[255, 199, 69]./255,'FontSize',fsize1-3+fsizeAdd,...
            'FontName','Arial','Callback',@adjustBreaks,...
            'Visible','on');

        doneBreaksIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
            'String',{'Done with breaks'},...
            'Position',figscale*[840,49,120,24],'Units','normalized',...
            'BackgroundColor',[255, 199, 69]./255,'FontSize',fsize1-3+fsizeAdd,...
            'FontName','Arial','Callback',@doneBreaks,...
            'Visible','off');

        breaksApplyIn = coralUi(@uicontrol,figscale,[14 700 458 200 42],UserFig,'Style','pushbutton',...
            'String',{'Add/remove';'core breaks'},'Visible','off',...
            'Position',figscale*[720,460,160,40],'Units','normalized','BackgroundColor',[0.612, 0.576, 0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@breaksApply);

        breaksSetIn = coralUi(@uicontrol,figscale,[13 700 510 200 25],UserFig,'Style','Edit','String','Enter band # above break','Visible','off',...
            'Position',figscale*[720,510,160,25],'Units','normalized','FontName','Arial');

        breaksIn = coralUi(@uilistbox,figscale,13,UserFig,'Items',{''},'Visible','off',...
            'Position',figscale*[770,310,60,110],'FontName','Arial');

        breaksTextIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','text','String','Breaks list:',...
            'Position',figscale*[700,422,200,25],'Units','normalized',...
            'ForegroundColor',[0.58,0.97,0.82],'Visible','off',...
            'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','BackGroundColor','none');

        viewNotesIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
            'String',{'View core notes'},...
            'Position',figscale*[840,15,120,24],'Units','normalized',...
            'BackgroundColor',[255, 199, 69]./255,'FontSize',fsize1-3+fsizeAdd,...
            'FontName','Arial','Callback',@viewNotes,...
            'Visible','on');

        hideNotesIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
            'String',{'Hide notes'},...
            'Position',figscale*[840,15,120,24],'Units','normalized',...
            'BackgroundColor',[255, 189, 68]/256,'FontSize',fsize1-3+fsizeAdd,...
            'FontName','Arial','Callback',@hideNotes,...
            'Visible','off');

        editNotesIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton',...
            'String',{'Edit notes'},...
            'Position',figscale*[840,350,100,25],'Units','normalized',...
            'BackgroundColor',[255, 189, 68]/256,'FontSize',fsize1-2+fsizeAdd,...
            'FontName','Arial','Callback',@editNotes,...
            'Visible','off');

        editNotesDoneIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton',...
            'String',{'Done'},...
            'Position',figscale*[840,350,100,25],'Units','normalized',...
            'BackgroundColor',[255, 189, 68]/256,'FontSize',fsize1-2+fsizeAdd,...
            'FontName','Arial','Callback',@editNotesDone,...
            'Visible','off');

        htextNotes = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String',' ','BackGroundColor','w',...
            'Position',figscale*[660,380,300,250],'Units','normalized','FontSize',fsize1-4,'FontName','Arial','Visible','off');

        if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
            editingNotesBox = [];
        end

        function editNotes(source,eventdata)

            check_notes = double(coralDir.textdata{dirRow,7});
            brks = find(check_notes==36);
            if length(brks>0)
                theseNotes = cell(length(brks)+1,1);
                lastPlace = 1;
                for ic = 1:length(brks)
                    theseNotes{ic} = char(check_notes(lastPlace:brks(ic)-1));
                    lastPlace = brks(ic)+1;
                end
                theseNotes{ic+1} = char(check_notes(lastPlace:end));
            else
                theseNotes = char(check_notes);
            end

            editingNotesBox = coralUi(@uitextarea,figscale,14,UserFig,'Position',figscale*[660,380,400,280],...
                'Value',theseNotes,'BackGroundColor','w',...
                'ValueChangedFcn',@(textarea,event) notesEntered(textarea));

            set(editNotesIn,'Visible','off')
            set(hideNotesIn,'Visible','off')
            set(editNotesDoneIn,'Visible','on')

        end

        function editNotesDone(source,eventdata)

            set(editNotesIn,'Visible','on')
            set(hideNotesIn,'Visible','on')
            set(editNotesDoneIn,'Visible','off')
            set(editingNotesBox,'Visible','off')

            functionsOff

            if notes_edited == 1
                check_notes = editingNotesBox.Value{1};
                if length(editingNotesBox.Value)>1
                    for ic = 2:length(editingNotesBox.Value)
                        check_notes = strcat(check_notes,' $',editingNotesBox.Value{ic});
                    end
                end
                check_notes = double(check_notes);
                check_notes(check_notes==61) = 45; % convert = to -

                try
                    [noteConn,noteWork,noteSnapshot,noteCatalog,noteCleanup]=coralEditStart();
                    noteRow=coralDirectoryRow(noteCatalog,coralName,sectionName,true);
                    assert(coralOwner(noteCatalog,noteRow,saveFileName,admin) && ...
                       strcmp(noteCatalog.textdata{noteRow,7},coralDir.textdata{dirRow,7}), ...
                       'CoralCT:Conflict','Notes changed or permission denied.')
                    noteCatalog.textdata{noteRow,7}=char(check_notes);
                    coralCommitCatalog(noteConn,noteWork,noteSnapshot,noteCatalog)
                    coralDir.textdata{dirRow,7}=char(check_notes);
                    notes_edited=0;
                catch
                    functionsOn
                    set(editingNotesBox,'Visible','on'); set(editNotesDoneIn,'Visible','on')
                    set(editNotesIn,'Visible','off'); set(hideNotesIn,'Visible','off');
                    uialert(UserFig,'Notes were not confirmed. Check access and whether another user edited this section. Copy your notes before leaving.','CoralCache')
                    return
                end
            end
            functionsOn
            viewNotes
        end

        notes_edited = 0;
        function notesEntered(textarea)
            val = textarea.Value;
            % Check each element of text area cell array for text
            for k = 1:length(val)
                if(~isempty(val{k}))
                    notes_edited = 1;
                    break;
                end
            end
        end


        function viewNotes(source,eventdata)

            set(htextNotes,'Position',figscale*[660,380,300,250]);

            set(viewNotesIn,'Visible','off')
            set(hideNotesIn,'Visible','on')

            if ~comparing && (strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows'))
                set(editNotesIn,'Visible','on')
            end

            set(brightnessIn,'Visible','off')
            set(contrastIn,'Visible','off')
            set(thickSetIn,'Visible','off')
            set(locSetIn,'Visible','off')
            set(rotSetIn,'Visible','off')
            set(thickIn,'Visible','off')
            set(positionIn,'Visible','off')
            set(rotationIn,'Visible','off')
            set(htext1,'Visible','off')
            set(htext2,'Visible','off')
            set(htext3,'Visible','off')
            set(htext4,'Visible','off')
            set(htext5,'Visible','off')
            set(htext6,'Visible','off')
            set(lblBright,'Visible','off')
            set(lblContrast,'Visible','off')
            set(lblThick,'Visible','off')
            set(lblPos,'Visible','off')
            set(lblRot,'Visible','off')
            set(projIn,'Visible','off')


            check_notes = double(coralDir.textdata{dirRow,7});
            brks = find(check_notes==36);
            if length(brks>0)
                theseNotes = cell(length(brks)+1,1);
                lastPlace = 1;
                for ic = 1:length(brks)
                    theseNotes{ic} = char(check_notes(lastPlace:brks(ic)-1));
                    lastPlace = brks(ic)+1;
                end
                theseNotes{ic+1} = char(check_notes(lastPlace:end));
            else
                theseNotes = cell(1);
                theseNotes{1} = char(check_notes);
            end

            notes_text_label = theseNotes;%char(check_notes);
            notes_text_wrapped = cell(length(notes_text_label),1);
            counter = 0;
            for ic = 1:length(notes_text_label)
                set(htextNotes,'String',notes_text_label{ic})
                notes_text_wrapped{ic} = textwrap(htextNotes,{htextNotes.String});
                counter = counter+length(notes_text_wrapped{ic});
            end
            full_length_notes = cell(counter,1);
            counter2 = 0;
            for ic = 1:length(notes_text_wrapped)
                if length(notes_text_wrapped{ic}) > 1
                    for ic2 = 1:length(notes_text_wrapped{ic})
                        counter2 = counter2+1;
                        full_length_notes{counter2} = notes_text_wrapped{ic}{ic2};
                    end
                else
                    counter2 = counter2+1;
                    full_length_notes{counter2} = notes_text_wrapped{ic}{1};
                end
            end

            set(htextNotes,'String',full_length_notes,'Units','pixels',...
                'Position',figscale*[660,380,400,280],'Units','normalized','FontSize',coralWinSize(fsize1-4,12,figscale),...
                'FontName','Arial','HorizontalAlignment','left','Visible','on');

        end

        function hideNotes(source,eventdata)

            set(viewNotesIn,'Visible','on')
            set(hideNotesIn,'Visible','off')
            set(htextNotes,'Visible','off')

            if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
                set(editNotesIn,'Visible','off')
            end

            set(brightnessIn,'Visible','on')
            set(contrastIn,'Visible','on')
            set(htext2,'Visible','on')
            set(htext3,'Visible','on')
            if ct == 1
                set(htext1,'Visible','on')
                set(htext4,'Visible','on')
                set(htext5,'Visible','on')
                set(htext6,'Visible','on')
                set(lblThick,'Visible','on')
                set(lblPos,'Visible','on')
                set(lblRot,'Visible','on')
                set(projIn,'Visible','on')
                set(thickIn,'Visible','on')
                set(positionIn,'Visible','on')
                set(rotationIn,'Visible','on')
                set(thickSetIn,'Visible','on')
                set(locSetIn,'Visible','on')
                set(rotSetIn,'Visible','on')
            end
            set(lblBright,'Visible','on')
            set(lblContrast,'Visible','on')

        end

        % create pushbutton to disable automatic band detection
        autoDisableIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Disable'},...
            'Position',figscale*[700,15,120,30],'Units','normalized',...
            'BackgroundColor',[1.00,0.81,0.58],'FontSize',fsize1,...
            'FontName','Arial','Callback',@autoDisable,...
            'Visible','off');

        % create pushbutton to disable automatic band detection
        autoEnableIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Enable'},...
            'Position',figscale*[700,15,120,30],'Units','normalized',...
            'BackgroundColor',[255, 199, 69]./255,'FontSize',fsize1,...
            'FontName','Arial','Callback',@autoEnable,...
            'Visible','on');

        lblAutoDetection = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','Automatic band detection:','BackgroundColor','none',...
            'Position',figscale*[660,75,200,20],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Units','normalized',...
            'ForegroundColor','w');

        lblAutoDetectionEnabled = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','Enabled',...
            'BackgroundColor','none','Position',figscale*[660,55,200,20],...
            'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Units','normalized',...
            'Visible','off','ForegroundColor','w');

        lblAutoDetectionDisabled = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','Disabled',...
            'BackgroundColor','none','Position',figscale*[660,55,200,20],...
            'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Units','normalized',...
            'Visible','on','ForegroundColor','w');

        autoDetectionToggle = 0; % disabled

        % Function to reset defaults
        function autoDisable(source,eventdata)

            set(autoDisableIn,'Visible','off')
            set(lblAutoDetectionEnabled,'Visible','off')
            set(autoEnableIn,'Visible','on')
            set(lblAutoDetectionDisabled,'Visible','on')

            autoDetectionToggle = 0; % disabled

        end

        % Function to reset defaults
        function autoEnable(source,eventdata)

            set(autoDisableIn,'Visible','on')
            set(lblAutoDetectionEnabled,'Visible','on')
            set(autoEnableIn,'Visible','off')
            set(lblAutoDetectionDisabled,'Visible','off')

            autoDetectionToggle = 1; % enabled

        end


        % Create option for being done with this scan

        % create pushbutton for this
        doneIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
            'String',{'Save and exit'},...
            'Position',figscale*[660,160,200,40],'Units','normalized','BackgroundColor',[0.96,0.51,0.58],'FontSize',fsize1,'FontName','Arial','Callback',@done_Callback);

        % temporarily turn off default mode buttons
        function functionsOff
            set(qcTools(isgraphics(qcTools)),'Enable','off')
            if ~isempty(observerView), observerView.enable('off'); end
            set(clickIn,'Enable','off')
            set(dispAiIn,'Enable','off')
            set(jumpIn,'Enable','off')
            set(eraseIn,'Enable','off')
            set(deleteIn,'Enable','off')
            set(insertIn,'Enable','off')
            set(defaultIn,'Enable','off')
            set(doneIn,'Enable','off')
            set(processIn,'Enable','off')
            set(dispSmoothBandsIn,'Enable','off')
            set(dispInterpClicksIn,'Enable','off')
            set(filterEditIn,'Enable','off')
            set(autoEnableIn,'Enable','off')
            set(viewNotesIn,'Enable','off')
            set(editBreaksIn,'Enable','off')
            set(saveScreenshotIn,'Enable','off')
            set(viewScreenshotsIn,'Enable','off')
        end

        function functionsOn
            set(qcTools(isgraphics(qcTools)),'Enable','on')
            if ~isempty(observerView), observerView.enable('on'); end
            set(clickIn,'Enable','on')
            if ~bandEditorOpen
                set(dispAiIn,'Enable','on');
            end
            set(jumpIn,'Enable','on')
            set(eraseIn,'Enable','on')
            set(deleteIn,'Enable','on')
            set(insertIn,'Enable','on')
            set(defaultIn,'Enable','on')
            set(doneIn,'Enable','on')
            set(processIn,'Enable','on')
            set(dispSmoothBandsIn,'Enable','on')
            set(dispInterpClicksIn,'Enable','on')
            set(filterEditIn,'Enable','on')
            set(autoEnableIn,'Enable','on')
            set(viewNotesIn,'Enable','on')
            set(editBreaksIn,'Enable','on')
            set(saveScreenshotIn,'Enable','on')
            set(viewScreenshotsIn,'Enable','on')
        end

        % Function to save user inputs and close
        function done_Callback(source,eventdata)

            setappdata(UserFig,'CoralBusy',true)
            freeExitBusy=onCleanup(@()coralFreeBusy(UserFig));
            functionsOff
            pause(0.01)

            if ~comparing
                
                try
                    saveBandMap()
                catch
                    functionsOn
                    uialert(UserFig,'Could not save your map locally. Check free space and folder permissions. Keep this view open.','CoralCT')
                    return
                end
                try
                    requireScanAccess(coralName,sectionName);
                    outgoingNet=coralSectionNet(coralDir,dirRow);
                    freeOutbound=onCleanup(@()coralCloseRemote(outgoingNet));
                    coralPutVerified(outgoingNet,fullfile(fileOpen,[name2search '.mat']),false)
                catch
                    functionsOn
                    uialert(UserFig,'Your map is saved locally. The upload was not confirmed. Check access and connection, then retry Save and exit.','CoralCache')
                    return
                end
            end

            bandFrame = [];
            set(UserFig,'Color',themeColor2)
            exitClickMode
            resetAxes
            mainMenu
            moveOn = 1;

            functionsOn

        end


        % Create option for being done with this scan and processing growth

        % create pushbutton for this
        processIn = coralUi(@uicontrol,figscale,15,UserFig,'Style','pushbutton',...
            'String',{'Process growth'},...
            'Position',figscale*[660,110,200,40],'Units','normalized','BackgroundColor',[0.61,0.86,0.57],'FontSize',fsize1,'FontName','Arial','Callback',@process_Callback);


        % Create option for identifying the next band
        % create pushbutton for this
        if ct == 1
            clickIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton',...
                'String',{'Identify next band'},...
                'Position',figscale*[20,710,305,26],'Units','normalized','BackgroundColor',[255, 224, 153]./255,'FontSize',fsize1,'FontName','Arial','Callback',@click_Callback);

        else
            clickIn = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton',...
                'String',{'Identify next band'},...
                'Position',figscale*[20,710,305,26],'Units','normalized','BackgroundColor',[0.97,0.90,0.61],'FontSize',fsize1,'FontName','Arial','Callback',@clickXray_Callback);

        end

        % Create option for being done with the band that's in progress
        % create pushbutton for this
        doneBandIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
            'String',{'Done with band'},'Visible','off',...
            'Position',figscale*[350,730,200,60],'Units','normalized','BackgroundColor',[38, 171, 209]./255,'FontSize',fsize1,'FontName','Arial','Callback',@doneBand_Callback);

        % Function to stop identifying this band
        function doneBand_Callback(source,eventdata)

            % The click loop checkpoints after committing the final action.
            x1 = []; y1 = [];

            % this toggles within the click band function to be done with
            % clickings:
            areWeDone = 1;
            uiresume(UserFig)
        end


        % Create option for redoing the band that's in progress

        % create pushbutton for this
        redoBandIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
            'String',{'Redo this band'},'Visible','off',...
            'Position',figscale*[600,730,200,60],'Units','normalized','BackgroundColor',[245, 100, 41]./255,'FontSize',fsize1,'FontName','Arial','Callback',@redoBand_Callback);

        UndoLastClickIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
            'String',{'Undo last click'},'Visible','off',...
            'Position',figscale*[600,650,200,60],'Units','normalized','BackgroundColor',[0.76,0.45,0.45],'FontSize',fsize1,'FontName','Arial','Callback',@UndoClick_Callback);

        oops=0; % initialize this here
        function redoBand_Callback(source,eventdata)
            oops = 1; % this toggles within the click band function
            areWeDone = 1;
            uiresume(UserFig)
        end

        pointActions = [];
        pendingInk = gobjects(0);
        function UndoClick_Callback(~,~)
            if isempty(pointActions), return, end
            dropPending(pointActions==pointActions(end))
        end

        function dropPending(actionRows)
            x(actionRows) = []; y(actionRows) = [];
            pointActions(actionRows) = [];
            x1 = []; y1 = [];
            delete(pendingInk(isgraphics(pendingInk)))
            pendingInk = gobjects(0);
            if ct
                temp_bands(:) = 0;
            end
            for group = unique(pointActions)
                showPending(find(pointActions==group))
            end
            if ct, circlePlot, end
            if isempty(x), set(UndoLastClickIn,'Visible','off'), end
        end

        function showPending(actionRows)
            if isempty(actionRows), return, end
            pendingX = x(actionRows);
            pendingY = y(actionRows);
            if ct
                spanCols = max(1,slab-1):min(col,slab+1);
                for ixPending = actionRows(:)'
                    bandRow = round(x(ixPending)/hpxS);
                    temp_bands(bandRow,spanCols) = layers-round(y(ixPending)/pxS);
                end
            end
            if isscalar(actionRows)
                ink = scatter(ha,pendingX,pendingY,100,3000);
            else
                [pendingX,byX] = sort(pendingX);
                ink = plot(ha,pendingX,pendingY(byX),'-','Color','white');
            end
            set(ink,'HitTest','off','PickableParts','none','Tag','CoralCurrentClick')
            pendingInk(end+1) = ink;
        end

        function recordPending()
            if isempty(x1), return, end
            valid = isfinite(x1) & isfinite(y1) & ...
                round(x1/hpxS)>=1 & round(x1/hpxS)<=size(userBands,1) & ...
                round(y1/pxS)>=1 & round(y1/pxS)<=layers-double(ct);
            x1 = reshape(x1(valid),1,[]);
            y1 = reshape(y1(valid),1,[]);
            if isempty(x1), return, end
            pIdx = numel(x)+(1:numel(x1));
            x(pIdx) = x1;
            y(pIdx) = y1;
            pointActions(pIdx) = max([0 pointActions])+1;
            showPending(pIdx)
            set(UndoLastClickIn,'Visible','on')
            set(drawDeleteBox1In,'Visible','on')
        end

        function dropInsideBox()
            actionRows = x>=area2delete(1) & x<=area2delete(1)+area2delete(3) & ...
                y>=area2delete(2) & y<=area2delete(2)+area2delete(4);
            plot(ha,x(actionRows),y(actionRows),'yx','markersize',15,'HitTest','off','PickableParts','none','Tag','CoralCurrentClick');
            dropPending(actionRows)
            need2delete = 0;
            if ~isempty(roi) && isvalid(roi), delete(roi), end
        end

        function checkpointAfterClick()
            try
                saveBandMap()
            catch saveFailure
                errordlg(['The edited band is still in memory. Retry saving before leaving the scan. ' ...
                    saveFailure.message],'Band save failed','modal')
            end
        end


        % REMOVED: users can just use the jump to band function and set it
        % to 1
        % Create option for returning to band 1. This is just a simplification of
        % the jump-to-band feature

        % create pushbutton for this
        % resetBandIn = uicontrol(UserFig,'Style','pushbutton',...
        %     'String',{'Return to band 1'},'Units','normalized',...
        %     'Position',figscale*[850,730,200,40],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@resetBand_Callback);

        % functin to go back to band 1
        % function resetBand_Callback(source,eventdata)
        %     j = 0; % j to 0 (because then next band will be 1)
        %
        %     % update label that says what the next band will be
        %     textClick = sprintf('Next band will be band %s',num2str(round(j+1)));
        %     %lblClick = uicontrol(UserFig,'Style','text','String',textClick,'Position',figscale*[50,680,220,25],'BackgroundColor',[1,1,1],'FontSize',fsize1,'FontName','Arial');
        %     set(lblClick,'String',textClick)
        %
        %     set(lblCheck,'Visible','off')
        %
        %     % Update the axial plot
        %     circlePlot
        % end

        % Create response options for auto-band identification
        % Defaults
        acceptProposed = 0;
        continueAuto = 0;

        % accept this and try more auto-detection
        acceptButMoreProposedIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
            'String',{'Accept and continue automatic on this band'},...
            'Position',figscale*[680,665,405,60],'Units','normalized','BackgroundColor',[38, 171, 209]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@acceptButMoreProposed_Callback);

        function acceptButMoreProposed_Callback(source,eventdata)
            acceptProposed = 1;
            continueAuto = 1;
        end

        % accept this but switch to manual
        acceptButManualProposedIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
            'String',{'Accept and continue manual clicks on this band'},...
            'Position',figscale*[680,600,405,60],'Units','normalized','BackgroundColor',[117, 209, 237]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@acceptButManualProposed_Callback);

        function acceptButManualProposed_Callback(source,eventdata)
            acceptProposed = 1;
            continueAuto = 0;
        end

        % accept this and be done with the band
        acceptAndDoneProposedIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
            'String',{'Accept and done with this band'},...
            'Position',figscale*[680,730,405,60],'Units','normalized','BackgroundColor',[0, 150, 194]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@acceptAndDoneProposed_Callback);

        function acceptAndDoneProposed_Callback(source,eventdata)
            acceptProposed = 1;
            continueAuto = 0;
            % The click loop commits the accepted proposal before saving.
            areWeDone = 1;
        end

        % reject this but try again with auto-detection
        rejectAndAutoProposedIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
            'String',{'Reject and try again with automatic'},...
            'Position',figscale*[680,535,405,60],'Units','normalized','BackgroundColor',[253, 138, 49]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@rejectAndAutoProposed_Callback);

        function rejectAndAutoProposed_Callback(source,eventdata)
            acceptProposed = 2;
            continueAuto = 1;
        end

        % reject this and switch to manual clicking
        rejectAndManualProposedIn = coralUi(@uicontrol,figscale,16,UserFig,'Style','pushbutton',...
            'String',{'Reject and continue manual clicks on this band'},...
            'Position',figscale*[680,470,405,60],'Units','normalized','BackgroundColor',[245, 100, 41]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@rejectAndManualProposed_Callback);

        function rejectAndManualProposed_Callback(source,eventdata)
            acceptProposed = 2;
            continueAuto = 0;
        end

        % All of these buttons are initially set to visibility off
        set(acceptButMoreProposedIn,'Visible','off')
        set(acceptButManualProposedIn,'Visible','off')
        set(acceptAndDoneProposedIn,'Visible','off')
        set(rejectAndAutoProposedIn,'Visible','off')
        set(rejectAndManualProposedIn,'Visible','off')

        if ct == 1
            % Create an axis for displaying the axial cross-section
            ha2 = uiaxes(UserFig,'Units','Pixels','Position',figscale*[875,40,200,200],'Units','normalized','Color','none','xcolor','k','ycolor','k');
            hold(ha2,'on')
            ha2.InteractionOptions.DatatipsSupported = 'off';
            ha2.InteractionOptions.ZoomSupported = "off";
            ha2.InteractionOptions.PanSupported = "off";
        end

        % Create an axis for displaying the main sagital plane
        ha = uiaxes(UserFig,'Units','Pixels','Position',figscale*[50,50,600,600],'Units','normalized','Color','none','xcolor','k','ycolor','k');
        set(ha,'XTick',[]);
        ha.InteractionOptions.DatatipsSupported = 'off';

        hz = zoom(ha);
        hp = pan(UserFig);
        hz.ActionPostCallback = @zoomPostCallback;
        hp.ActionPostCallback = @zoomPostCallback;
        scalebar = [];
        scalebar1 = [];
        scalebar2 = [];
        scaleText = [];
        scale_mm = 10;
        %set(UserFig,'WindowscrollWheelFcn', @zoomPostCallback);
        set(UserFig,'WindowButtonUpFcn', @doNothing);
        % button for checking latest version

        ha.Toolbar.Visible = 'off';

        function doNothing(obj,evd)
        end

        % Generate the icons here so the GitHub script needs no image files.
        img_hand=coralPublicIcon('pan');
        img_zoomin=coralPublicIcon('in');
        img_zoomout=coralPublicIcon('out');

        panIn = coralToolButton(UserFig,figscale,460,img_hand,themeColor1,'on',@panfun,'Pan');
        panOut = coralToolButton(UserFig,figscale,460,img_hand,themeColor1-0.3,'off',@stoppanfun,'Stop panning');

        %panon = 0;
        function panfun(obj,evd)
            set(panIn,'Visible','off')
            set(panOut,'Visible','on')
            set(zoomInIn,'Visible','on')
            set(zoomInOut,'Visible','off')
            zoom(ha,'off')
            pan(ha,'on')
            %panon = 1;
            %zoomon = 0;
        end
        function stoppanfun(obj,evd)
            set(panIn,'Visible','on')
            set(panOut,'Visible','off')
            pan(ha,'off')
            %panon = 0;
        end

        zoomInIn = coralToolButton(UserFig,figscale,490,img_zoomin,themeColor1,'on',@zoominfun,'Zoom in');
        zoomInOut = coralToolButton(UserFig,figscale,490,img_zoomin,themeColor1-0.3,'off',@stopzoominfun,'Stop zooming');

        %zoomon = 0;
        function zoominfun(obj,evd)
            set(zoomInIn,'Visible','off')
            set(zoomInOut,'Visible','on')
            set(panIn,'Visible','on')
            set(panOut,'Visible','off')
            pan(ha,'off')
            zoom(ha,'on')
            %zoomon = 1;
            %panon = 0;
        end
        function stopzoominfun(obj,evd)
            set(zoomInIn,'Visible','on')
            set(zoomInOut,'Visible','off')
            zoom(ha,'off')
            %zoomon = 0;
        end

        zoomOutIn = coralToolButton(UserFig,figscale,520,img_zoomout,themeColor1,'on',@zoomoutfun,'Zoom out');

        function zoomoutfun(obj,evd)
            set(panIn,'Visible','on')
            set(panOut,'Visible','off')
            set(zoomInIn,'Visible','on')
            set(zoomInOut,'Visible','off')
            zoom(ha,'off')
            pan(ha,'off')
            zoom(ha,'out')
        end

        function zoomPostCallback(obj,evd)
            set(lblLoading,'Visible','on')
            %iptSetPointerBehavior(ha, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', [NaN,NaN]))
            pause(0.01)
            set(panIn,'Enable','off')
            set(panOut,'Enable','off')
            set(zoomInIn,'Enable','off')
            set(zoomInOut,'Enable','off')
            set(zoomOutIn,'Enable','off')

            functionsOff

            ys = get(ha,'YLim');
            xs = get(ha,'XLim');
            delete(scalebar)
            delete(scalebar1)
            delete(scalebar2)
            delete(scaleText)
            % if panon == 1
            %     hp('Enable','off')
            % end
            % if zoomon == 1
            %     set(hz,'Enable','off')
            % end
            pause(0.01)
            %dispSlab
            if ct == 1
                if smoothedBandsDrawn == 0
                    drawAndLabelBands
                else
                    drawAndLabelSmoothedBands
                end
            else
                if smoothedBandsDrawn == 0
                    drawAndLabelBandsXray
                else
                    drawAndLabelSmoothedBandsXray
                end
            end
            % if ct ==  1
            %     scalebar = patch(ha,xs(1)+[range(xs)*0.05, range(xs)*0.05, range(xs)*0.05+scale_mm,...
            %         range(xs)*0.05+scale_mm, range(xs)*0.05],...
            %         ys(1)+[range(ys)*0.03, range(ys)*0.035, range(ys)*0.035,...
            %         range(ys)*0.03, range(ys)*0.03],themeColor1,'EdgeColor','none');
            %     scalebar1 = patch(ha,xs(1)+[range(xs)*0.05, range(xs)*0.05, range(xs)*0.055,...
            %         range(xs)*0.055, range(xs)*0.05],...
            %         ys(1)+[range(ys)*0.02, range(ys)*0.045, range(ys)*0.045,...
            %         range(ys)*0.02, range(ys)*0.02],themeColor1,'EdgeColor','none');
            %     scalebar2 = patch(ha,xs(1)+[range(xs)*0.045+scale_mm, range(xs)*0.045+scale_mm, range(xs)*0.05+scale_mm,...
            %         range(xs)*0.05+scale_mm, range(xs)*0.045+scale_mm],...
            %         ys(1)+[range(ys)*0.02, range(ys)*0.045, range(ys)*0.045,...
            %         range(ys)*0.02, range(ys)*0.02],themeColor1,'EdgeColor','none');
            %     scaleText = text(ha,xs(1)+range(xs)*0.06+scale_mm,...
            %         ys(1)+range(ys)*0.03,'10 mm','FontSize',fsize1-2+fsizeAdd,'FontWeight','bold',...
            %         'Color',themeColor1,'VerticalAlignment','bottom');
            % else
            %     scalebar = patch(ha,xs(1)+[range(xs)*0.05, range(xs)*0.05, range(xs)*0.05+scale_mm,...
            %         range(xs)*0.05+scale_mm, range(xs)*0.05],...
            %         ys(2)-[range(ys)*0.03, range(ys)*0.035, range(ys)*0.035,...
            %         range(ys)*0.03, range(ys)*0.03],themeColor1,'EdgeColor','none');
            %     scalebar1 = patch(ha,xs(1)+[range(xs)*0.05, range(xs)*0.05, range(xs)*0.055,...
            %         range(xs)*0.055, range(xs)*0.05],...
            %         ys(2)-[range(ys)*0.02, range(ys)*0.045, range(ys)*0.045,...
            %         range(ys)*0.02, range(ys)*0.02],themeColor1,'EdgeColor','none');
            %     scalebar2 = patch(ha,xs(1)+[range(xs)*0.045+scale_mm, range(xs)*0.045+scale_mm, range(xs)*0.05+scale_mm,...
            %         range(xs)*0.05+scale_mm, range(xs)*0.045+scale_mm],...
            %         ys(2)-[range(ys)*0.02, range(ys)*0.045, range(ys)*0.045,...
            %         range(ys)*0.02, range(ys)*0.02],themeColor1,'EdgeColor','none');
            %     scaleText = text(ha,xs(1)+range(xs)*0.06+scale_mm,...
            %         ys(2)-range(ys)*0.03,'10 mm','FontSize',fsize1-2+fsizeAdd,'FontWeight','bold',...
            %         'Color',themeColor1,'VerticalAlignment','bottom');
            % end
            set(panIn,'Enable','on')
            set(panOut,'Enable','on')
            set(zoomInIn,'Enable','on')
            set(zoomInOut,'Enable','on')
            set(zoomOutIn,'Enable','on')
            set(lblLoading,'Visible','off')
            % if zoomon == 1
            %     zoom(ha,'on')
            % end
            % if panon == 1
            %     pan(ha,'on')
            % end
            functionsOn
            pause(0.01)
        end

        % accept this but switch to manual
        drawDeleteBox1In = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Draw a box to delete';'clicks on this band'},'Visible','off',...
            'Position',figscale*[850   730   200    60],'Units','normalized','BackgroundColor',[255, 199, 69]./255,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@drawDeleteBox1);

        lblExplainBox = coralUi(@uicontrol,figscale,[12 842 606 216 39],UserFig,'Style','text','String',{'Deletes points in the box,';'including in the red slab.'},'BackgroundColor','none',...
            'Position',figscale*[850,610,200,30],'FontSize',fsize1-4,'FontName','Arial','Units','normalized','Visible','off','Foregroundcolor','w');

        need2delete = 0;
        area2delete = [];
        roi = [];
        function drawDeleteBox1(source,eventdata)
            roi = drawrectangle(ha);
            if ~isvalid(roi) || numel(roi.Position)~=4 || any(roi.Position(3:4)<=0), return, end
            x1 = []; y1 = [];
            need2delete = 1;
            area2delete = roi.Position;
            uiresume(UserFig);
        end

        drawDeleteBox2In = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Draw a box to delete';'clicks on this band';'in axial view below'},'Visible','off',...
            'Position',figscale*[850   650   200    60],'Units','normalized','BackgroundColor',[255, 189, 68]/256,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@drawDeleteBox2);

        need2delete2 = 0;
        area2delete2 = [];
        roi2 = [];
        function drawDeleteBox2(source,eventdata)
            set(lblExplainBox,'Visible','on')
            roi2 = drawrectangle(ha2);
            set(lblExplainBox,'Visible','off')
            if ~isvalid(roi2) || numel(roi2.Position)~=4 || any(roi2.Position(3:4)<=0), return, end
            x1 = []; y1 = [];
            need2delete2 = 1;
            area2delete2 = roi2.Position;
            uiresume(UserFig);
        end

        viewScreenshotsIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
            'String',{'View screenshots'},'Visible','on',...
            'Position',figscale*[980,15,125,24],'Units','normalized','BackgroundColor',[255, 224, 153]./255,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@viewScreenshots);

        saveScreenshotIn = coralUi(@uicontrol,figscale,12,UserFig,'Style','pushbutton',...
            'String',{'Snap screenshot'},'Visible','on',...
            'Position',figscale*[980,49,125,24],'Units','normalized','BackgroundColor',[255, 224, 153]./255,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@screenShot);

        function screenShot(source,eventdata)
            snapCore = coralName; snapPart = sectionName; snapAccount = saveFileName;
            snapRow = coralDirectoryRow(coralDir,snapCore,snapPart,true);
            [snapServer,snapFolder] = coralScanRemote(coralDir,snapRow);
            snapButton = saveScreenshotIn;
            stopEditFig = [];
            keepEditingAnnotations = 0;
            sshotFig = [];
            try
            functionsOff
            set(saveScreenshotIn,'Enable','off')
            drawnow
            %checksizefig = get(UserFig,'Position');
            %sshotFig = uifigure('Visible','on','units','normalized','Position',[checksizefig(1)*0.3,checksizefig(2),checksizefig(4),checksizefig(4)],'Color','k');
            sshotFig = uifigure('Visible','on','Position',...
                [(this_screen(3)-1112*figscale)/4,(this_screen(4)-800*figscale)/2,800*figscale,800*figscale],'Color','k');
            sshotFig.CloseRequestFcn = @closeSnap;
            %t = uipanel(sshotFig,'units','normalized','Position',[0,0,1,1]);
            %set(t,'HighLightColor','white','BackgroundColor','k','BorderWidth', 4);
            sshotperim = uiaxes(sshotFig,'units','normalized','Position',[0,0,1,1]);
            set(sshotperim,'Color','k','xcolor','w','ycolor','w','XTick',[],'YTick',[],'Box','on','LineWidth',3)
            
            sha1 = uiaxes(sshotFig,'units','normalized','Position',[0.0300    0.1100    0.7    0.8150]);
            set(sha1,'Color','k','xcolor','k','ycolor','k','XTick',[],'YTick',[])
            box on
            axcopy = copyobj(ha.Children,sha1);
            set(sha1,'PlotBoxAspectRatio',[1 1 1])
            set(sha1,'DataAspectRatio',[1 1 1])
            set(sha1,'Colormap',colormap('bone'))
            set(sha1,'CLim',contra);
            set(sha1,'YLim',get(ha,'YLim'),'XLim',get(ha,'XLim'))
            t = datetime('now') ;
            t.Format = 'dd-MMM-uuuu HH:mm a';
            text(sha1,0.01,0.01,strcat([saveFileName,': ',char(t)]),'Color','y','units','normalized','FontSize',fsize1-2+fsizeAdd)
            if strcmp(sectionName,'')
                dispTitleName = coralName;
            else
                dispTitleName = [coralName,' ',sectionName];
            end
            dispTitleName0 = double(dispTitleName);
            idxUnderScore = find(dispTitleName0==95);
            if length(idxUnderScore)
                dispTitleName = [];
                idxUnderScore = [0, idxUnderScore];
                for jjj = 2:length(idxUnderScore)
                    dispTitleName = [dispTitleName, dispTitleName0(idxUnderScore(jjj-1)+1:idxUnderScore(jjj)-1),92, 95];
                end
                dispTitleName = char([dispTitleName, dispTitleName0(idxUnderScore(jjj)+1:end)]);
            else
                %dispTitleName = coralName;
            end
            
            title(sha1,dispTitleName,'Color',themeColor1)

            if ct == 1
                sha2 = uiaxes(sshotFig,'units','normalized','Position',[0.7500    0.1100    0.2    0.2]);
                hold on
                set(sha2,'Color','k','xcolor','k','ycolor','k','XTick',[],'YTick',[])
                axcopy = copyobj(ha2.Children,sha2);
                set(sha2,'PlotBoxAspectRatio',[1 1 1])
                set(sha2,'DataAspectRatio',[1 1 1])
                set(sha2,'Colormap',colormap('bone'))
                set(sha2,'CLim',contra);
            else
                set(sha1,'YDir','reverse')
            end

            closeSnapIn = coralUi(@uicontrol,figscale,12,sshotFig,'Style','pushbutton',...
                'String',{'Close window'},'Visible','on',...
                'Position',figscale*[10,765,130,24],'Units','normalized','BackgroundColor',[245, 100, 41]./255,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@closeSnap);
            catch captureFailure
                closeSnap([],[])
                functionsOn
                reportScanError(captureFailure)
                return
            end

            function closeSnap(source,eventdata)
                keepEditingAnnotations = 0;
                if ~isempty(stopEditFig) && isgraphics(stopEditFig), delete(stopEditFig), end
                if ~isempty(sshotFig) && isgraphics(sshotFig), delete(sshotFig), end
                if isgraphics(snapButton), set(snapButton,'Enable','on'), end
            end

            drawAnnotationIn = coralUi(@uicontrol,figscale,12,sshotFig,'Style','pushbutton',...
                'String',{'Draw textbox'},'Visible','on',...
                'Position',figscale*[160,765,140,24],'Units','normalized','BackgroundColor',[253, 138, 49]./255,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@drawAnnote);

            textCol = [0.6 0.8 1];

            chooseColorIn = coralUi(@uicontrol,figscale,12,sshotFig,'Style','pushbutton',...
                'String',{'Choose text color'},'Visible','on',...
                'Position',figscale*[320,765,140,24],'Units','normalized','BackgroundColor',textCol,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@chooseColor);

            function chooseColor(source,eventdata)
                pickedColor = uisetcolor(textCol);
                if numel(pickedColor)==3
                    textCol = pickedColor;
                    set(chooseColorIn,'BackgroundColor',textCol)
                end
            end

            editAnnotationsIn = coralUi(@uicontrol,figscale,12,sshotFig,'Style','pushbutton',...
                'String',{'Edit annotations'},'Visible','on',...
                'Position',figscale*[480,765,140,24],'Units','normalized','BackgroundColor',[255, 199, 69]./255,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@editAnnotations);

            editAnnotationsOut = [];

            function editAnnotations(source,eventdata)
                set(editAnnotationsIn,'Visible','off')
                stopEditFig = uifigure('Visible','on','Position',figscale*[800+50,900-26,182,26],'Color','k');
                stopEditFig.CloseRequestFcn = @editAnnotationsDone;
                editAnnotationsOut = coralUi(@uicontrol,figscale,12,stopEditFig,'Style','pushbutton',...
                    'String',{'Done Editing'},'Visible','on',...
                    'Position',figscale*[1,1,180,24],'Units','normalized','BackgroundColor',[255,96,92]./256,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@editAnnotationsDone);
                keepEditingAnnotations = 1;
                plotedit(sshotFig)
                posMain = get(sha1,'Position');
                while keepEditingAnnotations == 1 && isgraphics(sha1)
                    if sum(posMain - get(sha1,'Position'))==0
                    else
                        set(sha1,'Position',posMain)
                    end
                    pause(0.01)
                end

                function editAnnotationsDone(source,eventdata)
                    keepEditingAnnotations = 0;
                    plotedit(sshotFig,'off')
                    set(editAnnotationsIn,'Visible','on')
                    delete(stopEditFig)
                end

            end

            function drawAnnote(source,eventdata)
                boxLoc = drawrectangle(sha1);
                if ~isvalid(boxLoc) || numel(boxLoc.Position)~=4 || any(boxLoc.Position(3:4)<=0), return, end
                posText = [(boxLoc.Position(1)-min(get(sha1,'XLim')))/range(get(sha1,'XLim'))*0.7+0.03,...
                    (boxLoc.Position(2)-min(get(sha1,'YLim')))/range(get(sha1,'YLim'))*0.8150*0.85+0.11+0.065,...
                    (boxLoc.Position(3))/range(get(sha1,'XLim'))*(0.7-0.03),...
                    (boxLoc.Position(4))/range(get(sha1,'YLim'))*(0.8150-0.11)];
                annotationIn = uitextarea(sshotFig,'Position',posText*800,...
                    'ValueChangedFcn',@(textarea,event) textEntered2(textarea),...
                    'FontColor','white','BackGroundColor','k','Visible','on');
                delete(boxLoc);
                text_entered = 0;
                annotationValue = {};
                function textEntered2(textarea)
                    annotationValue = textarea.Value;
                    for k = 1:length(annotationValue)
                        if(~isempty(annotationValue{k}))
                            text_entered = 1;
                            break;
                        end
                    end
                end
                while text_entered==0 && isgraphics(sshotFig) && isgraphics(annotationIn)
                    pause(0.05)
                end
                if ~isgraphics(sshotFig) || ~isgraphics(annotationIn), return, end
                tbox = annotation(sshotFig,"textbox");
                tbox.String = annotationValue;
                tbox.Position = posText;
                tbox.FontSize = 12;
                tbox.EdgeColor = 'none';
                tbox.Color = textCol;
                delete(annotationIn)
            end

            labCol = [rand rand rand]*0.7+0.3;
            drawLineIn = coralUi(@uicontrol,figscale,12,sshotFig,'Style','pushbutton',...
                'String',{'Measure line'},'Visible','on',...
                'Position',figscale*[640,765,140,24],'Units','normalized','BackgroundColor',labCol,'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@drawLine);

            lineLoc = [];
            function drawLine(source,eventdata)
                lineLoc = drawline(sha1,'Color',labCol);
                if ~isvalid(lineLoc) || ~isequal(size(lineLoc.Position),[2 2]), return, end
                thisMeasure = sqrt(((lineLoc.Position(2,2)-lineLoc.Position(1,2)))^2 + ...
                    ((lineLoc.Position(2,1)-lineLoc.Position(1,1)))^2);
                lineLoc.Label = ['   ',num2str(round(thisMeasure*100)/100),' mm'];
                lineLoc.LabelAlpha = 0.7;
                labCol = [rand rand rand]*0.7+0.3;
                drawLineIn.BackgroundColor = labCol;
                addlistener(lineLoc,'MovingROI',@changeLine);
                addlistener(lineLoc,'ROIMoved',@changeLine);
            end

            function changeLine(src,evt)
                thisMeasure = sqrt(((src.Position(2,2)-src.Position(1,2)))^2 + ...
                    ((src.Position(2,1)-src.Position(1,1)))^2);
                src.Label = ['   ',num2str(round(thisMeasure*100)/100),' mm'];
                src.LabelAlpha = 0.7;
            end

            screenShotToServerIn = coralUi(@uicontrol,figscale,15,sshotFig,'Style','pushbutton',...
                'String',{'Send to server'},'Visible','on',...
                'Units','normalized','Position',[0.8,0.5,0.15,0.075],'BackgroundColor',[1 0.65 0],'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@screenShotToServer);

            function screenShotToServer(~,~)
                if ~isgraphics(screenShotToServerIn) || strcmp(screenShotToServerIn.Enable,'off'), return, end
                screenShotToServerIn.Enable = 'off';
                try
                    if moveOn || ~isgraphics(ha) || ~strcmp(coralName,snapCore) || ...
                            ~strcmp(sectionName,snapPart) || ~strcmp(saveFileName,snapAccount)
                        error('CoralCT:ChangedCore','Reopen the original scan and take another screenshot.')
                    end
                    if ~isgraphics(sshotFig) || strcmp(sshotFig.Visible,'off') || (~isdeployed && batchStartupOptionUsed)
                        error('CoralCT:HiddenScreenshot','Use a visible screenshot window in an interactive CoralCT session.')
                    end
                    liveRow = requireScanAccess(snapCore,snapPart);
                    [liveServer,liveFolder] = coralScanRemote(coralDir,liveRow);
                    if snapServer~=liveServer || ~strcmp(snapFolder,liveFolder)
                        error('CoralCT:ChangedCore','The scan location changed. Reopen this section.')
                    end
                    uploadConn = coralSectionNet(coralDir,liveRow);
                    closeUpload = onCleanup(@()coralCloseRemote(uploadConn));
                    remoteImages = dir(uploadConn);
                    [~,nextImage] = coralSnapNames({remoteImages.name});
                    shotDir = tempname;
                    mkdir(shotDir)
                    discardShot = onCleanup(@()coralRemoveDraft(shotDir));
                    outgoingImage = fullfile(shotDir,nextImage);
                    exportgraphics(sshotFig,outgoingImage,'BackgroundColor','k')
                    coralPutVerified(uploadConn,outgoingImage,true)
                    if isgraphics(screenShotToServerIn)
                        screenShotToServerIn.String = 'Sent';
                        screenShotToServerIn.Enable = 'on';
                    end
                catch uploadFailure
                    if isgraphics(screenShotToServerIn)
                        screenShotToServerIn.Enable = 'on';
                        screenShotToServerIn.String = 'Retry';
                    end
                    reportScanError(uploadFailure)
                end
            end
            functionsOn
            set(snapButton,'Enable','off')
        end

        dispSmoothBandsIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Show smoothed bands'},'Visible','off',...
            'Position',figscale*[220   15   210    30],'Units','normalized','BackgroundColor',[1 0.65 0],'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@dispSmoothBands);

        dispInterpClicksIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Show interpolated clicks'},'Visible','off',...
            'Position',figscale*[220   15   210    30],'Units','normalized','BackgroundColor','y','FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@dispIntClicks);

        smoothedBandsDrawn = 0;

        function dispSmoothBands(source,eventdata)
            functionsOff
            set(dispInterpClicksIn,'Visible','on')
            set(dispSmoothBandsIn,'Visible','off')
            smoothedBandsDrawn = 1;
            if ct == 1
                drawAndLabelSmoothedBands
            else
                drawAndLabelSmoothedBandsXray
            end
            functionsOn
        end

        function dispIntClicks(source,eventdata)
            functionsOff
            set(dispInterpClicksIn,'Visible','off')
            set(dispSmoothBandsIn,'Visible','on')
            smoothedBandsDrawn = 0;
            if ct == 1
                drawAndLabelBands
            else
                drawAndLabelBandsXray
            end
            functionsOn
        end
        bandEditorOpen = false;
        dispAiIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'AI'},'Visible','off',...
            'Position',figscale*[170   15   40    30],'Units','normalized','BackgroundColor',[1 0.65 0],'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@EditBandCoordinatesButtonPushed);

        function EditBandCoordinatesButtonPushed(app, event)
            bandEditorOpen = true;
            set(dispAiIn,'Enable','off');

            % Record rotation and matrix dimensions when editor opens
            editorAngle = x_ang;
            editorSize = size(userBands);

            % Extract all nonzero annotations
            idx = find(userBands ~= 0);

            if ct
                [r,c,b] = ind2sub(size(userBands),idx);
            else
                [c,b] = ind2sub(size(userBands),idx);
                r = ones(size(c));
            end

            z = double(userBands(idx));

            % Convert voxel indices to physical coordinates
            x_mm = (c - 1) .* hpxS;
            y_mm = (r - 1) .* hpxS;
            z_mm = (z - 1) .* pxS;

            % Assemble coordinate matrix
            coords = [b, x_mm, y_mm, z_mm];

            % Sort by band, y, and x
            coords = sortrows(coords, [1 3 2]);

            % Convert coordinates to CSV text
            header = "band,x_mm,y_mm,z_mm";

            rows = compose('%d,%.12g,%.12g,%.12g', ...
                coords(:,1), ...
                coords(:,2), ...
                coords(:,3), ...
                coords(:,4));

            initialText = strjoin([header; rows], newline);

            % Open coordinate editor
            editorLocations = idx;
            editorValues = userBands(idx);
            editorBreaks = breaksBands;
            CoralCT_BandEditor(initialText,@applyCurrentCoordinates,editorAngle,viewText);
            function applyCurrentCoordinates(editedText)
                % A nonmodal editor must never overwrite newer edits in the main window.
                if ~isgraphics(dispAiIn) || ~isgraphics(clickIn) || comparing || ...
                        ~strcmp(get(clickIn,'Enable'),'on') || ~strcmp(get(clickIn,'Visible'),'on') || ...
                        ~isequaln(editorBreaks,breaksBands) || ~isequal(editorLocations,find(userBands)) || ...
                        ~isequaln(editorValues,userBands(editorLocations))
                    error('CoralCT:StaleEditor','The main window is busy or the map has changed. Return to the scan and reopen the coordinate editor.')
                end
                UpdateBandCoordinates(editedText,editorAngle,editorSize)
                editorLocations = find(userBands);
                editorValues = userBands(editorLocations);
                editorBreaks = breaksBands;
            end
        end

        function CoralCT_BandEditor(initialText, applyFcn, x_ang, viewText)

            % initialText: Existing band coordinates as text
            % applyFcn: Function handle to update CoralCT annotations

            % Create new window
            fig = uifigure( 'Visible','on',...
                'Name', sprintf( ...
                'CoralCT Band Editor - Rotation %.1f degrees', x_ang), ...
                'Position', [200 150 850 650], ...
                'Resize', 'on');

            % Create grid layout
            grid = uigridlayout(fig, [5 3]);

            grid.RowHeight = {25, 79, '1x', 25, 35};
            grid.ColumnWidth = {'1x', 120, 120};
            grid.Padding = [10 10 10 10];

            % Instructions
            lbl = coralUi(@uilabel,1,14,grid, ...
                'Text', 'Edit one voxel per row. Keep all points you want to retain, then click Apply Changes.');

            lbl.Layout.Row = 1;
            lbl.Layout.Column = [1 3];

            % Keep the original, zero-based CSV convention. Display the
            % conversion at the current rotation without changing any data.
            if ct
                mapping = sprintf(['x_mm = Y (slice) - %.9g    y_mm = X (left to right) - %.9g    ' ...
                    'z_mm = Z (depth) - %.9g'],hpxS,hpxS,pxS);
                current = sprintf('Center slice x_mm = %.12g. CSV values start at zero. Depth is measured from the top of the core.', ...
                    (slab-1)*hpxS);
                guide = {['Viewer   ' char(viewText)],mapping,current};
            else
                guide = {'X-ray viewer. The CSV starts at zero on each axis.', ...
                    sprintf('x_mm = horizontal position - %.9g    y_mm = 0    z_mm = depth - %.9g',hpxS,pxS)};
            end
            viewLabel = uilabel(grid, ...
                'Text', guide, 'WordWrap','on','Tag','CoralCoordinateGuide', ...
                'FontName', 'Courier New', ...
                'FontSize', 12, ...
                'FontColor', [0 0 0.6], ...
                'FontWeight', 'bold');

            viewLabel.Layout.Row = 2;
            viewLabel.Layout.Column = [1 3];

            % Main text editing area
            txt = uitextarea(grid, ...
                'FontName', 'Courier New', ...
                'FontSize', 13, ...
                'WordWrap', 'off', ...
                'Editable', 'on', ...
                'Value', splitlines(string(initialText)));

            txt.Layout.Row = 3;
            txt.Layout.Column = [1 3];

            % Status message
            status = coralUi(@uilabel,1,14,grid, ...
                'Text', 'Ready', ...
                'FontColor', [0.3 0.3 0.3]);

            status.Layout.Row = 4;
            status.Layout.Column = [1 3];

            % Apply button
            applyButton = coralUi(@uibutton,1,14,grid, ...
                'Text', 'Apply Changes', ...
                'ButtonPushedFcn', @(~,~) applyChanges());

            applyButton.Layout.Row = 5;
            applyButton.Layout.Column = 2;

            % Close button
            closeButton = coralUi(@uibutton,1,14,grid, ...
                'Text', 'Close', ...
                'ButtonPushedFcn', @(~,~) delete(fig));

            closeButton.Layout.Row = 5;
            closeButton.Layout.Column = 3;
            fig.DeleteFcn = @restoreAiButton;
            function restoreAiButton(~,~)
                bandEditorOpen = false;
                if isgraphics(dispAiIn) && isgraphics(clickIn)
                    set(dispAiIn,'Enable',get(clickIn,'Enable'));
                end
            end

            % Callback for applying changes
            function applyChanges()

                try

                    % Convert text area contents to a single string
                    newText = strjoin(string(txt.Value), newline);

                    % Pass text back to CoralCT
                    applyFcn(newText);

                    status.Text = 'Changes successfully applied.';
                    status.FontColor = [0 0.5 0];

                catch ME
                    if strcmp(ME.identifier,'CoralCT:CancelledBreakReview')
                        status.Text = 'Cancelled. No changes applied.';
                        status.FontColor = [0.3 0.3 0.3];
                        return
                    end
                    status.Text = 'Changes could not be applied.';
                    status.FontColor = [0.8 0 0];

                    uialert(fig, ME.message, 'Annotation Error');

                end

            end

        end

        function UpdateBandCoordinates(txt, editorAngle, editorSize)

            % Ensure rotation has not changed
            if x_ang ~= editorAngle
                error(['Core rotation has changed. ' ...
                    'Close and reopen the coordinate editor.']);
            end

            % Ensure matrix dimensions have not changed
            if ~isequal(size(userBands), editorSize)
                error('Annotation matrix dimensions have changed.');
            end

            % Parse CSV text
            coords = ParseBandCoordinates(txt);

            % Extract coordinates
            b = coords(:,1);
            x_mm = coords(:,2);
            y_mm = coords(:,3);
            z_mm = coords(:,4);

            % Convert physical coordinates to voxel indices
            c = round(x_mm ./ hpxS) + 1;
            r = round(y_mm ./ hpxS) + 1;
            z = round(z_mm ./ pxS) + 1;

            % Validate band numbers
            if any(b < 1 | b > size(userBands,2+ct) | b ~= round(b))
                error('Invalid band number.');
            end

            % Validate row indices
            if ct, editorShape = [size(userBands,1) size(userBands,2) size(userBands,3)];
            else, editorShape = [1 size(userBands,1) size(userBands,2)]; end
            if any(r < 1 | r > editorShape(1))
                error('One or more row coordinates are outside the core.');
            end

            % Validate column indices
            if any(c < 1 | c > editorShape(2))
                error('One or more column coordinates are outside the core.');
            end

            % Validate vertical indices
            if any(z < 1 | z > layers)
                error('Invalid vertical slice number.');
            end

            % Convert coordinates to linear indices
            idx = sub2ind(editorShape,r,c,b);

            % Check for conflicting placements
            if numel(unique(idx)) ~= numel(idx)
                error(['Multiple points occupy the same horizontal ' ...
                    'voxel within a band.']);
            end

            newUserBands = zeros(size(userBands), 'like', userBands);
            newUserBands(idx) = z;

            if isequal(userBands,newUserBands), return, end
            prior = userBands;
            priorBreaks = breaksBands;
            priorCount = totBands;
            priorFrame = bandFrame;
            priorIndex = j;
            [changedBands,removedBands,removedSamples] = coralChangeSummary(prior,newUserBands,ct);
            if removedSamples>0
                action = 'Apply changes';
                if ~any(newUserBands(:)), action = 'Clear visible map'; end
                prompt = sprintf(['%d bands changed, %d bands removed. ' ...
                    '%d existing points would be replaced or removed in this view. Save this edit?'], ...
                    changedBands,removedBands,removedSamples);
                answer = questdlg(prompt,'Review band coordinates',action,'Cancel','Cancel');
                if ~strcmp(answer,action)
                    error('CoralCT:CancelledBreakReview','Cancelled without changes.')
                end
            end
            [candidateBreaks,candidateCount,approved] = breaksForTextEdit(prior,newUserBands,priorBreaks,ct);
            if ~approved
                error('CoralCT:CancelledBreakReview','Cancelled without changes.')
            end
            if ~isgraphics(clickIn) || ~strcmp(clickIn.Visible,'on') || ~strcmp(clickIn.Enable,'on') || ...
                    ~isequaln(prior,userBands) || ~isequaln(priorBreaks,breaksBands) || x_ang~=editorAngle
                error('CoralCT:StaleEditor','Reopen the editor. The current map or view changed.')
            end
            candidateFrame = priorFrame;
            if ct
                oldUsed = any(candidateFrame.raster,1);
                newUsed = any(reshape(newUserBands,row*col,[]),1);
                for emptied = find(oldUsed & ~newUsed)
                    candidateFrame = coralIndexEdit(candidateFrame,'erase',emptied,prior,x_ang);
                end
                candidateFrame = coralCommit(candidateFrame,newUserBands,x_ang);
                candidateCount = max([candidateCount;candidateFrame.points(:,2)]);
            end
            disableAll
            try
                userBands = newUserBands;
                bandFrame = candidateFrame;
                breaksBands = candidateBreaks;
                totBands = candidateCount;
                j = min(j,totBands);
                set(lblClick,'String',sprintf('Next band will be band %d',j+1))
                updateBandLines
                if ct, circlePlot, end
                saveBandMap()
            catch editorFailure
                userBands = prior;
                bandFrame = priorFrame;
                breaksBands = priorBreaks;
                totBands = priorCount;
                j = priorIndex;
                set(lblClick,'String',sprintf('Next band will be band %d',j+1))
                try
                    updateBandLines
                    if ct, circlePlot, end
                catch restoreFailure
                    editorFailure = addCause(editorFailure,restoreFailure);
                end
                enableAll
                rethrow(editorFailure)
            end
            delete(findall(ha,'Tag','CoralCurrentClick'))
            enableAll

        end

        function coords = ParseBandCoordinates(txt)

            % Split text into individual lines
            lines = strip(splitlines(string(txt)));

            % Remove blank lines
            lines(lines == "") = [];

            % Validate header
            expectedHeader = "band,x_mm,y_mm,z_mm";

            if isempty(lines) || lines(1) ~= expectedHeader
                error('Invalid coordinate header.');
            end

            % Remove header
            lines(1) = [];

            % Preallocate coordinate matrix
            coords = zeros(numel(lines), 4);

            % Parse each line
            for i = 1:numel(lines)

                values = str2double(strip(split(lines(i), ',')));

                if numel(values) ~= 4 || ~isreal(values) || any(~isfinite(values))
                    error('Invalid coordinates on data row %d.', i);
                end

                coords(i,:) = values(:).';

            end

        end

        function syncBandIndices(action,k)
            if ct
                bandFrame = coralIndexEdit(bandFrame,action,k,userBands,x_ang);
            end
        end

        function saveBandMap()
            if comparing, error('CoralCT:ReadOnly','Cannot save a comparison map.'), end
            if ct
                bandFrame = coralCommit(bandFrame,userBands,x_ang);
            end
            savedMap = coralSaveFields(userBands,x_ang,bandFrame);
            savedMap.CoralCTversion = CoralCTversion;
            savedMap.contra = contra;
            savedMap.proj = proj;
            savedMap.thick = thick;
            savedMap.h3_width = h3_width;
            savedMap.h3_std = h3_std;
            savedMap.h3_defined = h3_defined;
            savedMap.breaksBands = breaksBands;
            if ct
                savedMap.coreMapFilter=struct('widthMM',mapMM(1),'sigmaMM',mapMM(2));
            end
            coralSafeMap(fullfile(fileOpen,[name2search '.mat']),savedMap)
        end

        function showCheckTools(mode)
            if isempty(qcTools), return, end
            set(qcTools,'Visible',mode)
            if comparing, qcTools(1).Visible = 'off'; end
            if qcTools(2).Value && strcmp(mode,'on')
                qcKey(1).String = sprintf('<= %.3g mm',qcLimits.nearMM);
                qcKey(2).String = sprintf('%.3g-%.3g mm',qcLimits.nearMM,qcLimits.farMM);
                qcKey(3).String = sprintf('> %.3g mm',qcLimits.farMM);
                qcKey(4).String = 'Samples';
                set(qcKey,'Visible','on')
            else
                set(qcKey,'Visible','off')
            end
        end

        function toggleSupport(~,~)
            showCheckTools('on')
            refreshSupport()
        end

        function editLimits(~,~)
            [qcLimits,changed] = coralSetLimits(qcLimits);
            if changed && qcTools(2).Value
                showCheckTools('on')
                refreshSupport()
            end
        end

        function refreshSupport()
            if comparing
                if ~isempty(observerView), observerView.support(qcTools(2).Value,qcLimits); end
                return
            end
            delete(findall(ha,'Tag','CoralBandSupport'))
            if ~qcTools(2).Value
                set(bandsPlot(isgraphics(bandsPlot)),'Visible','on')
                return
            end
            if ct
                samples = bandFrame.raster;
                drawn = ldbDraw;
            else
                samples = sparse(double(userBands));
                if smoothedBandsDrawn, drawn = LDBdata; else, drawn = userBands; end
            end
            if nnz(samples)==0, return, end
            paths = coralDisplayTraces(userBands,drawn,geometry,slab);
            coralPlotSupport(ha,samples,geometry,slab,paths,qcLimits,'-','CoralBandSupport')
            set(bandsPlot(isgraphics(bandsPlot)),'Visible','off')
        end

        function checkNow(~,~)
            checkBands(false);
        end

        function proceed = checkBands(processing)
            proceed = false;
            if comparing, return, end
            if bandEditorOpen
                warndlg('Finish and close the coordinate editor before checking the band map.','Check bands','modal')
                return
            end
            set(lblLoading,'String','Checking bands...','Visible','on')
            drawnow nocallbacks
            try
                aligned = userBands;
                if ct && x_ang~=0, aligned = coralRaster(bandFrame,0); end
                issues = coralBandQC(aligned,breaksBands,geometry,qcLimits);
                if ct
                    % A whole band can fall outside the crop or between voxels.
                    % Never let an empty final layer pass as unused padding.
                    active = find(any(reshape(aligned,row*col,[]),1),1,'last');
                    if isempty(active), active = 0; end
                    for missing = reshape(unique(bandFrame.points(bandFrame.points(:,2)>active,2)),1,[])
                        issues(end+1) = struct('block',true,'band',missing,'other',0, ...
                            'kind','Rotation','message',sprintf(['Band %d has no samples at 0 degrees. ' ...
                            'Review its original orientation and add support before processing.'],missing), ...
                            'r',0,'c',0);
                    end
                end
                aligned = [];
            catch problem
                set(lblLoading,'String','LOADING..','Visible','off')
                errordlg(problem.message,'Band checks could not finish','modal')
                return
            end
            set(lblLoading,'String','LOADING..','Visible','off')
            [proceed,focus] = coralReviewIssues(issues,processing,qcLimits,ct);
            if ~isempty(focus), showCheckedBand(focus), end
        end

        function showCheckedBand(issue)
            % Use the exact coordinate system used by the processing check.
            smoothedBandsDrawn = 0;
            if ct
                [userBands,bandFrame] = coralRaster(bandFrame,0);
                rotationIn.Value = 0;
                x_ang = 0;
                x_ang_new = 0;
                set(lblRot,'String',['0 ' char(176)])
                if issue.c>0
                    if isprop(positionIn,'Limits'), rangeMM = positionIn.Limits;
                    else, rangeMM = [positionIn.Min positionIn.Max]; end
                    positionIn.Value = max(rangeMM(1),min(rangeMM(2),issue.c*hpxS));
                    slab = round(positionIn.Value/hpxS);
                    slabPos = slab*hpxS;
                    set(lblPos,'String',sprintf('%.2f mm',slabPos))
                end
            end
            haveLims = 0;
            for num = [issue.band issue.other issue.band-1 issue.band+1]
                if num<1 || num>size(userBands,2+ct), continue, end
                if ct
                    [rr,cc,zz] = find(userBands(:,:,num));
                    distance = (rr-issue.r).^2 + (cc-slab).^2;
                else
                    [cc,~,zz] = find(userBands(:,num));
                    distance = (cc-issue.c).^2;
                end
                distance(~isfinite(zz) | zz<1 | zz>layers) = Inf;
                [dmin,nearest] = min(distance);
                if isempty(nearest) || ~isfinite(dmin), continue, end
                height = double(zz(nearest));
                if ct, height = layers-height; end
                half = max(12,round(12/pxS));
                window = [max(1,height-half) min(layers,height+half)]*pxS;
                if ct, width = row; else, width = col; end
                set(ha,'XLim',[1 width]*hpxS,'YLim',window)
                haveLims = 1;
                break
            end
            if ct
                drawAndLabelBands
                coralFillQCView(ha,corePlot,slabDraw,hpxS,pxS)
            else
                drawAndLabelBandsXray
                if haveLims, set(ha,'YLim',window), end
            end
            if issue.other
                hint = sprintf('Check bands %d and %d',issue.band,issue.other);
            else
                hint = sprintf('Check band %d',issue.band);
            end
            set(lblClick,'String',sprintf('%s  |  Next %d',hint,j+1))
        end

        function updateBandLines

            delete(bandsPlot(isgraphics(bandsPlot)))
            delete(findobj(ha,'Type','text','Color','yellow'))
            delete(findobj(ha,'Type','text','Color',[1 0.65 0]))
            if ~any(userBands(:))
                interpBandsPlotted = 0;
                xIntersect = [];
                yIntersect = [];
                hold(ha,'on')
                bandsPlot = plot(ha,NaN,NaN,'-','Color','y');
                hold(ha,'off')
                delete(findall(ha,'Tag','CoralBandSupport'))
                return
            end

            if ct == 1
                if smoothedBandsDrawn == 0

                    if max(max(max(userBands)))>0
                        totBands3 = find(max(max(userBands)));
                        LDBdata = zeros(row,col,max(totBands3));
                        for i4 = totBands3'
                            if max(max(userBands(:,:,i4)))>0
                                [r,c] = find(userBands(:,:,i4));
                                if ~isempty(r)
                                    v = zeros(1,length(r));
                                    for j2 = 1:length(r)
                                        v(j2) = userBands(r(j2),c(j2),i4);
                                    end
                                    warning('off','all');
                                    if numel(r)>=3 && rank([r(:)-r(1) c(:)-c(1)])==2
                                        LDBdata(:,:,i4) = permute(round(griddata(r,c,v,rowMesh,colMesh)),[2,1,3]);
                                    end
                                    warning('on','all');
                                end
                            end
                        end

                        LDBdata(isnan(LDBdata)) = 0;
                        ldbDraw = LDBdata;

                        reDrawLines
                        pause(0.001)
                        hold(ha,'on')
                        xIntersect = NaN(max(totBands3),1);
                        yIntersect = NaN(max(totBands3),1);
                        for i4 = totBands3'
                            if max(max(userBands(:,:,i4)))>0
                                [r,c] = find(LDBdata(:,slab,i4));
                                hold(ha,'on')
                                if length(r)>0
                                    if max(max(LDBdata(:,:,i4)))>0
                                        xIntersect(i4) = median(r)*hpxS;
                                        yIntersect(i4) = (LDBdata(round(median(r)),slab,i4)-layers)*-pxS;
                                        text(ha,xIntersect(i4),yIntersect(i4),num2str(i4),'Color','yellow','Clipping','on');
                                    end
                                end
                                hold(ha,'off')
                            end
                        end
                    end

                else

                    if max(max(max(userBands)))>0
                        totBands3 = find(max(max(userBands)));
                        LDBdata = zeros(row,col,length(userBands(1,1,1:max(totBands3))));
                        band_filt4plot = zeros(size(LDBdata));
                        surf_filt = h3;
                        for i4 = totBands3'
                            if max(max(userBands(:,:,i4)))>0
                                [r,c] = find(userBands(:,:,i4));
                                if isempty(r)
                                    break
                                end
                                v = zeros(1,length(r));
                                for j2 = 1:length(r)
                                    v(j2) = userBands(r(j2),c(j2),i4);
                                end
                                warning('off','all');
                                if numel(r)>=3 && rank([r(:)-r(1) c(:)-c(1)])==2
                                    LDBdata(:,:,i4) = permute(round(griddata(r,c,v,rowMesh,colMesh)),[2,1,3]);
                                end
                                warning('on','all');
                            end
                            band_filt4plot(:,:,i4) = nanconv(LDBdata(:,:,i4), surf_filt, 'nanout','edge');
                        end

                        LDBdata(isnan(LDBdata)) = 0;
                        band_filt4plot(isnan(band_filt4plot)) = 0;

                        ldbDraw = band_filt4plot;

                        reDrawLines
                        set(bandsPlot,'Color',[1 0.65 0])
                        pause(0.001)
                        hold(ha,'on')
                        xIntersect = NaN(max(totBands3),1);
                        yIntersect = NaN(max(totBands3),1);
                        for i4 = totBands3'
                            if max(max(userBands(:,:,i4)))>0
                                [r,c] = find(LDBdata(:,slab,i4));
                                hold(ha,'on')
                                if length(r)>0
                                    if max(max(LDBdata(:,:,i4)))>0
                                        xIntersect(i4) = median(r)*hpxS;
                                        yIntersect(i4) = (LDBdata(round(median(r)),slab,i4)-layers)*-pxS;
                                        text(ha,xIntersect(i4),yIntersect(i4),num2str(i4),'Color',[1 0.65 0],'Clipping','on');
                                    end
                                end
                                hold(ha,'off')
                            end
                        end
                    end
                end

            else
                if smoothedBandsDrawn == 0

                    smoothed_on = 0;
                    reDrawLines
                    pause(0.001)
                    hold(ha,'on')
                    totBands3 = find(max(userBands));
                    xIntersect = NaN(max(totBands3),1);
                    yIntersect = NaN(max(totBands3),1);
                    for i4 = totBands3
                        if max(max(userBands(:,i4)))>0
                            c = find(userBands(:,i4));
                            hold(ha,'on')
                            if length(c)>1
                                xIntersect(i4) = median(c)*hpxS;
                                interpLab = interp1(c,userBands(c,i4),round(median(c)));
                                text(ha,xIntersect(i4),interpLab*pxS,num2str(i4),'Color','y','Clipping','on');
                            end
                            hold(ha,'off')
                        end
                    end

                else

                    smoothed_on = 1;
                    totBands3 = find(max(userBands));
                    LDBdata = zeros(col,max(totBands3));
                    band_filt = NaN(size(LDBdata));
                    h2d = sum(h3);
                    h2mid = ceil(length(h3(:,1))/2);
                    for i4 = totBands3
                        if max(max(userBands(:,i4)))>0
                            c = find(userBands(:,i4));
                            if numel(c)<2, continue, end
                            this_band_interp = interp1(c,userBands(c,i4),min(c):max(c));

                            for i5 = min(c):max(c)
                                h2x = i5-h2mid:i5-h2mid+length(h2d)-1;
                                thisH2d = h2d;
                                thisH2d(h2x < min(c)) = [];
                                h2x(h2x < min(c)) = [];
                                thisH2d(h2x > max(c)) = [];
                                h2x(h2x > max(c)) = [];
                                h2x = h2x-min(c)+1;
                                thisH2d = thisH2d./sum(thisH2d);
                                band_filt(i5,i4) = sum(this_band_interp(h2x).*thisH2d);
                            end
                        end
                    end
                    LDBdata = band_filt;

                    reDrawLines
                    set(bandsPlot,'Color',[1 0.65 0])

                    pause(0.001)
                    hold(ha,'on')
                    xIntersect = NaN(max(totBands3),1);
                    yIntersect = NaN(max(totBands3),1);
                    for i4 = totBands3
                        if max(max(userBands(:,i4)))>0
                            c = find(LDBdata(:,i4));
                            hold(ha,'on')
                            if length(c)>0
                                if max(LDBdata(:,i4))>0
                                    xIntersect(i4) = median(c)*hpxS;
                                    yIntersect(i4) = (LDBdata(round(median(c)),i4))*pxS;
                                    text(ha,xIntersect(i4),yIntersect(i4),num2str(i4),'Color',[1 0.65 0],'Clipping','on');
                                end
                            end
                            hold(ha,'off')
                        end
                    end

                end

            end

            if ~comparing && ~isempty(qcTools) && qcTools(2).Value
                refreshSupport()
            end
            drawnow;

            function reDrawLines
                if haveLims == 0
                    xs = [min([1:row].*hpxS),max([1:row].*hpxS)];
                    ys = [min([1:layers].*pxS),max([1:layers].*pxS)];
                else
                    ys = get(ha,'YLim');
                    xs = get(ha,'XLim');
                end
                hold(ha,'on')
                band_lines = [NaN,NaN];
                counter = 1;
                if ct == 1
                    totBands3 = find(max(max(userBands)));
                else
                    totBands3 = find(max(userBands));
                end
                if ct == 1
                    for i4 = totBands3'
                        if max(max(userBands(:,:,i4)))>0
                            r = find(ldbDraw(:,slab,i4));
                            if length(r)>0
                                for i6 = 1:length(r)
                                    counter = counter+1;
                                    band_lines(counter,:) = [r(i6)*hpxS,(layers-ldbDraw(r(i6),slab,i4))*pxS];
                                end
                                band_lines(counter+1,:) = [NaN,NaN];
                                counter = counter+1;
                            end
                        end
                    end
                else
                    for i4 = totBands3
                        if max(userBands(:,i4))>0
                            if smoothed_on == 0
                                c = find(userBands(:,i4));
                                band_lines(counter+1:counter+length(c),:) = [c*hpxS,userBands(c,i4)*pxS];
                            else
                                c = find(LDBdata(:,i4));
                                band_lines(counter+1:counter+length(c),:) = [c*hpxS,LDBdata(c,i4)*pxS];
                            end
                            band_lines(counter+1+length(c),:) = [NaN,NaN];
                            counter = counter+length(c)+1;
                        end
                    end
                end
                band_lines(band_lines(:,2) > ys(2),:) = NaN;
                band_lines(band_lines(:,1) > xs(2),:) = NaN;
                band_lines(band_lines(:,2) < ys(1),:) = NaN;
                band_lines(band_lines(:,1) < xs(1),:) = NaN;
                bandsPlot = plot(ha,band_lines(:,1),band_lines(:,2),'-','Color','y');
                if length(band_lines)>2
                    interpBandsPlotted = 1;
                end
                hold(ha,'off')
            end

        end


        hideInterpIn = coralUi(@uicontrol,figscale,[14 220 10 210 30],UserFig,'Style','pushbutton',...
            'String',{'Hide interpolated bands'},'Visible','off',...
            'Position',figscale*[250   10   160    30],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@hideInterp);

        showInterpIn = coralUi(@uicontrol,figscale,[14 220 10 210 30],UserFig,'Style','pushbutton',...
            'String',{'Show interpolated bands'},'Visible','off',...
            'Position',figscale*[250   10   160    30],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'FontSize',fsize1-3+fsizeAdd,'FontName','Arial','Callback',@showInterp);

        function hideInterp(source,eventdata)
            set(bandsPlot,'Visible','off')
            set(findall(ha,'Tag','CoralBandSupport'),'Visible','off')
            set(hideInterpIn,'Visible','off')
            set(showInterpIn,'Visible','on')
        end

        function showInterp(source,eventdata)
            if qcTools(2).Value
                set(findall(ha,'Tag','CoralBandSupport'),'Visible','on')
            else
                set(bandsPlot,'Visible','on')
            end
            set(hideInterpIn,'Visible','on')
            set(showInterpIn,'Visible','off')
        end

        % button to adjust filtering
        filterEditIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Edit smoothing'},...
            'Position',figscale*[500,15,160,30],'Units','normalized',...
            'BackgroundColor',[0.99, 0.54, 0.19],'FontSize',fsize1-2+fsizeAdd,...
            'FontName','Arial','Callback',@editFilters,...
            'Visible','on');

        filterEditOut = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Go back'},...
            'Position',figscale*[500,15,160,30],'Units','normalized',...
            'BackgroundColor',[0.78,0.94,0.54],'FontSize',fsize1-2+fsizeAdd,...
            'FontName','Arial','Callback',@cancelEditFilters_fun,...
            'Visible','off');

        aboutEditFiltersIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'What is this?'},'Visible','off',...
            'Position',figscale*[700,400,100,30],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@aboutSmoothEdit_fun);

        aboutEditFiltersOut = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Go back'},'Visible','off',...
            'Position',figscale*[700,250,100,30],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@cancelAboutSmoothEdit_fun);

        wasUndoOn = 0;
        wasDrawBoxOn1 = 0;
        wasDrawBoxOn2 = 0;
        washideInterpOn = 0;
        wasMainScreen = 0;
        wasAutoOn = 0;
        wasSmoothingOn = 0;

        function editFilters(src,event)
            showCheckTools('off')

            %iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));
            %iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));

            set(corePlot,'ButtonDownFcn','')
            set(bandsPlot,'ButtonDownFcn','')

            if strcmp(get(UndoLastClickIn,'Visible'),'on')
                wasUndoOn = 1;
            else
                wasUndoOn = 0;
            end
            if strcmp(get(redoBandIn,'Visible'),'on')
                wasDrawBoxOn1 = 1;
            else
                wasDrawBoxOn1 = 0;
            end
            if strcmp(get(redoBandIn,'Visible'),'on')
                wasDrawBoxOn2 = 1;
            else
                wasDrawBoxOn2 = 0;
            end
            if strcmp(get(hideInterpIn,'Visible'),'on')
                washideInterpOn = 1;
            else
                washideInterpOn = 0;
            end
            if strcmp(get(dispInterpClicksIn,'Visible'),'on')
                wasSmoothingOn = 1;
            else
                wasSmoothingOn = 0;
            end

            if strcmp(get(clickIn,'Visible'),'on')
                wasMainScreen = 1;
                set(htext1,'Visible','off')
                set(htext2,'Visible','off')
                set(htext3,'Visible','off')
                set(htext4,'Visible','off')
                set(htext5,'Visible','off')
                set(htext6,'Visible','off')
                set(htext7,'Visible','off')
                set(htext8,'Visible','off')
                set(htext9,'Visible','off')
                set(brightnessIn,'Visible','off')
                set(contrastIn,'Visible','off')
                set(thickSetIn,'Visible','off')
                set(locSetIn,'Visible','off')
                set(rotSetIn,'Visible','off')
                set(thickIn,'Visible','off')
                set(positionIn,'Visible','off')
                set(rotationIn,'Visible','off')
                set(lblBright,'Visible','off')
                set(lblContrast,'Visible','off')
                set(lblThick,'Visible','off')
                set(lblPos,'Visible','off')
                set(lblRot,'Visible','off')
                set(projIn,'Visible','off')
                set(jumpSetIn,'Visible','off')
                set(jumpIn,'Visible','off')
                set(htext8b,'Visible','off')
                set(deleteSetIn,'Visible','off')
                set(deleteIn,'Visible','off')
                set(eraseSetIn,'Visible','off')
                set(eraseIn,'Visible','off')
                set(insertSetIn,'Visible','off')
                set(insertIn,'Visible','off')
                set(clickIn,'Visible','off')
                set(dispAiIn,'Visible','off')
                set(lblClick,'Visible','off')
                set(defaultIn,'Visible','off')
                set(doneIn,'Visible','off')
                set(processIn,'Visible','off')
                set(dispSmoothBandsIn,'Visible','off')
                set(dispInterpClicksIn,'Visible','off')
                set(viewNotesIn,'Visible','off')
                set(editBreaksIn,'Visible','off')
                set(lblAutoDetection,'Visible','off')
                if strcmp(get(autoDisableIn,'Visible'),'on')
                    wasAutoOn = 1;
                end
                set(autoDisableIn,'Visible','off')
                set(autoEnableIn,'Visible','off')
                set(saveScreenshotIn,'Visible','off')
                set(viewScreenshotsIn,'Visible','off')
                set(lblAutoDetectionEnabled,'Visible','off')
                set(lblAutoDetectionDisabled,'Visible','off')
            else
                wasMainScreen = 0;
            end

            set(calibrateProposedIn,'Visible','off')
            set(calibrateProposedOut,'Visible','off')
            set(filterEditIn,'Visible','off')
            set(filterEditOut,'Visible','on')
            set(aboutEditFiltersOut,'Visible','off')
            set(hideInterpIn,'Visible','off')
            set(showInterpIn,'Visible','off')
            set(saveScreenshotIn,'Visible','off')
            set(viewScreenshotsIn,'Visible','off')
            set(doneBandIn,'Visible','off')
            set(redoBandIn,'Visible','off')
            set(UndoLastClickIn,'Visible','off')
            set(drawDeleteBox1In,'Visible','off')
            set(drawDeleteBox2In,'Visible','off')

            drawnow
            pause(0.01)

            if ct == 1
                set(ha2,'Units','Pixels','Position',figscale*[875,40,200,200],'Units','normalized')
            end

            smoothParam1In = uicontrol(UserFig,'Style','slider',...
                'Position',figscale*[700,550,300,20],'Units','normalized',...
                'Min', 1,'Max', 10,'Value', h3_width/10,'Callback', @smoothParam1_Callback);

            smoothParam2In = uicontrol(UserFig,'Style','slider',...
                'Position',figscale*[700,475,300,20],'Units','normalized',...
                'Min', 1,'Max', 5,'Value', h3_std/10,'Callback', @smoothParam2_Callback);

            lblParam1 = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String',sprintf('Filter width: %s mm',num2str(smoothParam1In.Value)),'Position',figscale*[700,575,300,20],...
                'FontSize',fsize1-4,'FontName','Arial','Units','normalized','BackgroundColor','none','ForegroundColor','w');

            lblParam2 = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String',sprintf('Filter standard deviation: %s mm',num2str(smoothParam2In.Value)),'Position',figscale*[700,500,300,20],...
                'FontSize',fsize1-4,'FontName','Arial','Units','normalized','BackgroundColor','none','ForegroundColor','w');

            set(aboutEditFiltersIn,'Visible','on')

            if wasSmoothingOn == 0
                dispSmoothBands;
            end

        end

        function smoothParam1_Callback(src,event)
            conversion_factor = (1./hpxS).*0.1; %(pixels per 0.1mm)
            h3_width = smoothParam1In.Value*10;
            h3_std = smoothParam2In.Value*10;
            h3 = fspecial('gaussian',round(h3_width*conversion_factor), h3_std*conversion_factor);
            set(lblParam1,'String',sprintf('Filter width: %s mm',num2str(round(h3_width*10)/100)))
            set(lblParam2,'String',sprintf('Filter standard deviation: %s mm',num2str(round(h3_std*10)/100)))
            updateBandLines
        end

        function smoothParam2_Callback(src,event)
            conversion_factor = (1./hpxS).*0.1; %(pixels per 0.1mm)
            h3_width = smoothParam1In.Value*10;
            h3_std = smoothParam2In.Value*10;
            h3 = fspecial('gaussian',round(h3_width*conversion_factor), h3_std*conversion_factor);
            set(lblParam1,'String',sprintf('Filter width: %s mm',num2str(round(h3_width*10)/100)))
            set(lblParam2,'String',sprintf('Filter standard deviation: %s mm',num2str(round(h3_std*10)/100)))
            updateBandLines
        end

        function cancelEditFilters_fun(src,event)

            iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
            iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));

            set(filterEditIn,'Visible','on')
            set(filterEditOut,'Visible','off')
            set(calibrateProposedIn,'Visible','off')
            set(calibrateProposedOut,'Visible','off')
            set(smoothParam1In,'Visible','off')
            set(smoothParam2In,'Visible','off')
            set(lblParam1,'Visible','off')
            set(lblParam2,'Visible','off')
            set(aboutEditFiltersIn,'Visible','off')
            set(aboutEditFiltersOut,'Visible','off')
            set(htextAbout2,'Visible','off')
            if wasMainScreen == 1
                showCheckTools('on')
                set(htext2,'Visible','on')
                set(htext3,'Visible','on')
                set(htext7,'Visible','on')
                set(htext8,'Visible','on')
                set(htext9,'Visible','on')
                set(brightnessIn,'Visible','on')
                set(contrastIn,'Visible','on')
                if ct == 1
                    set(htext1,'Visible','on')
                    set(htext4,'Visible','on')
                    set(htext5,'Visible','on')
                    set(htext6,'Visible','on')
                    set(thickSetIn,'Visible','on')
                    set(locSetIn,'Visible','on')
                    set(rotSetIn,'Visible','on')
                    set(thickIn,'Visible','on')
                    set(positionIn,'Visible','on')
                    set(rotationIn,'Visible','on')
                    set(lblThick,'Visible','on')
                    set(lblPos,'Visible','on')
                    set(lblRot,'Visible','on')
                    set(projIn,'Visible','on')
                end
                set(lblBright,'Visible','on')
                set(lblContrast,'Visible','on')
                set(jumpSetIn,'Visible','on')
                set(jumpIn,'Visible','on')
                set(htext8b,'Visible','on')
                set(deleteSetIn,'Visible','on')
                set(deleteIn,'Visible','on')
                set(eraseSetIn,'Visible','on')
                set(eraseIn,'Visible','on')
                set(insertSetIn,'Visible','on')
                set(insertIn,'Visible','on')
                set(clickIn,'Visible','on')
                set(dispAiIn,'Visible','on')
                set(lblClick,'Visible','on')
                set(defaultIn,'Visible','on')
                set(doneIn,'Visible','on')
                set(processIn,'Visible','on')
                set(lblAutoDetection,'Visible','on')
                if wasSmoothingOn == 0
                    dispIntClicks
                    set(dispSmoothBandsIn,'Visible','on')
                    set(dispInterpClicksIn,'Visible','off')
                else
                    set(dispSmoothBandsIn,'Visible','off')
                    set(dispInterpClicksIn,'Visible','on')
                end
                set(viewNotesIn,'Visible','on')
                set(editBreaksIn,'Visible','on')
                if wasAutoOn
                    set(autoDisableIn,'Visible','on')
                    set(lblAutoDetectionEnabled,'Visible','on')
                else
                    set(autoEnableIn,'Visible','on')
                    set(lblAutoDetectionDisabled,'Visible','on')
                end
                set(saveScreenshotIn,'Visible','on')
                set(viewScreenshotsIn,'Visible','on')
            else
                if washideInterpOn == 1
                    set(hideInterpIn,'Visible','on')
                else
                    set(showInterpIn,'Visible','on')
                end
                set(saveScreenshotIn,'Visible','on')
                set(viewScreenshotsIn,'Visible','on')
                set(doneBandIn,'Visible','on')
                set(redoBandIn,'Visible','on')

                if wasUndoOn == 1
                    set(UndoLastClickIn,'Visible','on')
                else
                    set(UndoLastClickIn,'Visible','off')
                end
                if wasDrawBoxOn1 == 1
                    set(drawDeleteBox1In,'Visible','on')
                else
                    set(drawDeleteBox1In,'Visible','off')
                end
                if wasDrawBoxOn2 == 1
                    set(drawDeleteBox2In,'Visible','on')
                else
                    set(drawDeleteBox2In,'Visible','off')
                end

                if ct
                    set(ha2,'Units','Pixels','Position',figscale*[675,100,400,400],'Units','normalized')
                end
            end
        end

        function cancelAboutSmoothEdit_fun(src,event)

            set(filterEditIn,'Visible','off')
            set(filterEditOut,'Visible','on')
            set(smoothParam1In,'Visible','on')
            set(smoothParam2In,'Visible','on')
            set(lblParam1,'Visible','on')
            set(lblParam2,'Visible','on')
            set(aboutEditFiltersIn,'Visible','on')
            set(aboutEditFiltersOut,'Visible','off')
            set(htextAbout2,'Visible','off')

        end

        function aboutSmoothEdit_fun(src,event)

            set(filterEditIn,'Visible','off')
            set(filterEditOut,'Visible','off')
            set(smoothParam1In,'Visible','off')
            set(smoothParam2In,'Visible','off')
            set(lblParam1,'Visible','off')
            set(lblParam2,'Visible','off')
            set(aboutEditFiltersIn,'Visible','off')
            set(aboutEditFiltersOut,'Visible','on')

            about_text_label2 = sprintf(['Smoothing bands works by filtering the locations ' ...
                'of clicks placed along each band. Here, you can choose two different ' ...
                'parameters of the smoothing filter. The idea is to smooth your bands to ' ...
                'approximately match the smoothness of the coral bands visible in the underlying ' ...
                'image. The larger the filter parameters, the smoother your bands will be. ' ...
                'Extension rate analyses are based on these smoothed bands, so this will influence ' ...
                'the output data. ']);

            set(htextAbout2,'String',about_text_label2)


            set(htextAbout2,'String',about_text_label2,'Visible','on','Units','pixels',...
                'Position',figscale*[650,300,400,300],'Units','normalized','HorizontalAlignment', 'left','BackgroundColor','none','ForegroundColor','w')

        end



        % Create functions that toggle sets of displays on or off:
        % default mode is what opens initially with ability to edit image
        % accept/reject mode occurs following auto-band detection
        % clicking mode occurs while defining a band

        function disableAll
            set(qcTools(isgraphics(qcTools)),'Enable','off')
            set(clickIn,'Enable','off')
            set(dispAiIn,'Enable','off')
            set(jumpIn,'Enable','off')
            set(eraseIn,'Enable','off')
            set(deleteIn,'Enable','off')
            set(insertIn,'Enable','off')
            set(projIn,'Enable','off')
            set(brightnessIn,'Enable','off')
            set(contrastIn,'Enable','off')
            set(thickSetIn,'Enable','off')
            set(locSetIn,'Enable','off')
            set(rotSetIn,'Enable','off')
            set(thickIn,'Enable','off')
            set(positionIn,'Enable','off')
            set(rotationIn,'Enable','off')
            set(defaultIn,'Enable','off')
            set(doneIn,'Enable','off')
            set(processIn,'Enable','off')
            set(dispSmoothBandsIn,'Enable','off')
            set(dispInterpClicksIn,'Enable','off')
            set(viewNotesIn,'Enable','off')
            set(editBreaksIn,'Enable','off')
            set(filterEditIn,'Enable','off')
            set(autoDisableIn,'Enable','off')
            set(autoEnableIn,'Enable','off')
            set(saveScreenshotIn,'Enable','off')
            set(viewScreenshotsIn,'Enable','off')
        end

        function enableAll
            set(qcTools(isgraphics(qcTools)),'Enable','on')
            set(clickIn,'Enable','on')
            if ~bandEditorOpen
                set(dispAiIn,'Enable','on');
            end
            set(jumpIn,'Enable','on')
            set(eraseIn,'Enable','on')
            set(deleteIn,'Enable','on')
            set(insertIn,'Enable','on')
            set(projIn,'Enable','on')
            set(brightnessIn,'Enable','on')
            set(contrastIn,'Enable','on')
            set(thickSetIn,'Enable','on')
            set(locSetIn,'Enable','on')
            set(rotSetIn,'Enable','on')
            set(thickIn,'Enable','on')
            set(positionIn,'Enable','on')
            set(rotationIn,'Enable','on')
            set(defaultIn,'Enable','on')
            set(doneIn,'Enable','on')
            set(processIn,'Enable','on')
            set(dispSmoothBandsIn,'Enable','on')
            set(dispInterpClicksIn,'Enable','on')
            set(viewNotesIn,'Enable','on')
            set(editBreaksIn,'Enable','on')
            set(filterEditIn,'Enable','on')
            set(autoDisableIn,'Enable','on')
            set(autoEnableIn,'Enable','on')
            set(saveScreenshotIn,'Enable','on')
            set(viewScreenshotsIn,'Enable','on')
        end

        function defaultMode
            showCheckTools('on')
            set(acceptButMoreProposedIn,'Visible','off')
            set(acceptButManualProposedIn,'Visible','off')
            set(acceptAndDoneProposedIn,'Visible','off')
            set(rejectAndAutoProposedIn,'Visible','off')
            set(rejectAndManualProposedIn,'Visible','off')
            set(brightnessIn,'Visible','on')
            set(contrastIn,'Visible','on')
            set(htext2,'Visible','on')
            set(htext3,'Visible','on')
            if ct == 1
                set(thickSetIn,'Visible','on')
                set(locSetIn,'Visible','on')
                set(rotSetIn,'Visible','on')
                set(thickIn,'Visible','on')
                set(positionIn,'Visible','on')
                set(rotationIn,'Visible','on')
                set(htext1,'Visible','on')
                set(htext4,'Visible','on')
                set(htext5,'Visible','on')
                set(htext6,'Visible','on')
                set(lblThick,'Visible','on')
                set(projIn,'Visible','on')
                set(lblPos,'Visible','on')
                set(lblRot,'Visible','on')
                set(ha2,'Units','Pixels','Position',figscale*[875,40,200,200],'Units','normalized')
                circlePlot
            end
            set(htext7,'Visible','on')
            set(htext8,'Visible','on')
            set(htext8b,'Visible','on')
            set(htext9,'Visible','on')
            set(lblBright,'Visible','on')
            set(lblContrast,'Visible','on')
            set(jumpSetIn,'Visible','on')
            set(jumpIn,'Visible','on')
            set(deleteSetIn,'Visible','on')
            set(eraseSetIn,'Visible','on')
            if previous_bands_fixing_mode == 1
                set(flipBandsIn,'Visible','on')
                set(twistBandsIn,'Visible','on')
                set(swapBandsIn,'Visible','on')
                set(shiftBandsIn,'Visible','on')
            end
            set(lblErased,'Visible','off')
            set(eraseIn,'Visible','on')
            set(deleteIn,'Visible','on')
            set(defaultIn,'Visible','on')
            set(doneIn,'Visible','on')
            set(clickIn,'Visible','on')
            set(dispAiIn,'Visible','on')
            set(doneBandIn,'Visible','off')
            set(redoBandIn,'Visible','off')
            set(drawDeleteBox1In,'Visible','off')
            set(drawDeleteBox2In,'Visible','off')
            set(UndoLastClickIn,'Visible','off')
            set(processIn,'Visible','on')
            if smoothedBandsDrawn == 0
                set(dispSmoothBandsIn,'Visible','on')
                set(dispInterpClicksIn,'Visible','off')
            else
                set(dispSmoothBandsIn,'Visible','off')
                set(dispInterpClicksIn,'Visible','on')
            end
            set(insertSetIn,'Visible','on')
            set(insertIn,'Visible','on')
            set(viewNotesIn,'Visible','on')
            set(editBreaksIn,'Visible','on')
            set(filterEditIn,'Visible','on')
            set(hideNotesIn,'Visible','off')
            set(htextNotes,'Visible','off')
            set(hideInterpIn,'Visible','off')
            set(showInterpIn,'Visible','off')
            set(saveScreenshotIn,'Visible','on')
            set(viewScreenshotsIn,'Visible','on')
            %set(filterEditIn,'Visible','off')
            set(filterEditOut,'Visible','off')
            set(zoomInIn,'Visible','on')
            set(zoomInOut,'Visible','off')
            set(panIn,'Visible','on')
            set(panOut,'Visible','off')
            set(zoomOutIn,'Visible','on')

            if comparing
                set(filterEditIn,'Visible','off')
                set(editNotesIn,'Visible','off')
                set(jumpSetIn,'Visible','off')
                set(jumpIn,'Visible','off')
                set(deleteSetIn,'Visible','off')
                set(eraseSetIn,'Visible','off')
                set(flipBandsIn,'Visible','off')
                set(twistBandsIn,'Visible','off')
                set(swapBandsIn,'Visible','off')
                set(shiftBandsIn,'Visible','off')
                set(eraseIn,'Visible','off')
                set(deleteIn,'Visible','off')
                set(doneIn,'String','Exit')
                set(clickIn,'Visible','off')
                set(dispAiIn,'Visible','off')
                set(processIn,'Visible','off')
                set(dispSmoothBandsIn,'Visible','off')
                set(dispInterpClicksIn,'Visible','off')
                set(insertSetIn,'Visible','off')
                set(insertIn,'Visible','off')

                set(flipBandsIn,'Visible','off')
                set(twistBandsIn,'Visible','off')
                set(swapBandsIn,'Visible','off')
                set(shiftBandsIn,'Visible','off')

                set(lblClick,'Visible','off')
                set(htext7,'Visible','off')
                set(htext8,'Visible','off')
                set(htext8b,'Visible','off')
                set(htext9,'Visible','off')
                set(autoDisableIn,'Visible','off')
                set(lblAutoDetection,'Visible','off')
                set(lblAutoDetectionEnabled,'Visible','off')
                set(lblAutoDetectionDisabled,'Visible','off')
                set(autoEnableIn,'Visible','off')
                set(saveScreenshotIn,'Visible','off')
                set(viewScreenshotsIn,'Visible','off')
                set(editBreaksIn,'Visible','off')


            end

        end

        function acceptRejectOn
            showCheckTools('off')
            set(acceptButMoreProposedIn,'Visible','on')
            set(acceptButManualProposedIn,'Visible','on')
            set(acceptAndDoneProposedIn,'Visible','on')
            set(rejectAndAutoProposedIn,'Visible','on')
            set(rejectAndManualProposedIn,'Visible','on')
            set(brightnessIn,'Visible','off')
            set(contrastIn,'Visible','off')
            set(thickSetIn,'Visible','off')
            set(locSetIn,'Visible','off')
            set(rotSetIn,'Visible','off')
            set(thickIn,'Visible','off')
            set(positionIn,'Visible','off')
            set(rotationIn,'Visible','off')
            set(htext1,'Visible','off')
            set(htext2,'Visible','off')
            set(htext3,'Visible','off')
            set(htext4,'Visible','off')
            set(htext5,'Visible','off')
            set(htext6,'Visible','off')
            set(htext7,'Visible','off')
            set(htext8,'Visible','off')
            set(htext8b,'Visible','off')
            set(htext9,'Visible','off')
            set(lblBright,'Visible','off')
            set(lblContrast,'Visible','off')
            set(lblThick,'Visible','off')
            set(lblPos,'Visible','off')
            set(lblRot,'Visible','off')
            set(jumpSetIn,'Visible','off')
            set(jumpIn,'Visible','off')
            set(flipBandsIn,'Visible','off')
            set(twistBandsIn,'Visible','off')
            set(swapBandsIn,'Visible','off')
            set(shiftBandsIn,'Visible','off')
            set(deleteSetIn,'Visible','off')
            set(eraseSetIn,'Visible','off')
            set(eraseIn,'Visible','off')
            set(deleteIn,'Visible','off')
            set(defaultIn,'Visible','off')
            set(projIn,'Visible','off')
            set(doneIn,'Visible','off')
            set(clickIn,'Visible','off')
            set(dispAiIn,'Visible','off')
            set(doneBandIn,'Visible','off')
            set(redoBandIn,'Visible','off')
            set(drawDeleteBox1In,'Visible','off')
            set(drawDeleteBox2In,'Visible','off')
            set(UndoLastClickIn,'Visible','off')
            set(processIn,'Visible','off')
            set(dispSmoothBandsIn,'Visible','off')
            set(dispInterpClicksIn,'Visible','off')
            set(insertSetIn,'Visible','off')
            set(insertIn,'Visible','off')
            set(hideInterpIn,'Visible','off')
            set(showInterpIn,'Visible','off')
            set(zoomInIn,'Visible','off')
            set(zoomInOut,'Visible','off')
            set(panIn,'Visible','off')
            set(panOut,'Visible','off')
            set(zoomOutIn,'Visible','off')
        end

        function clickingMode
            showCheckTools('off')
            set(acceptButMoreProposedIn,'Visible','off')
            set(acceptButManualProposedIn,'Visible','off')
            set(acceptAndDoneProposedIn,'Visible','off')
            set(rejectAndAutoProposedIn,'Visible','off')
            set(rejectAndManualProposedIn,'Visible','off')
            set(brightnessIn,'Visible','on')
            set(contrastIn,'Visible','on')
            set(thickSetIn,'Visible','off')
            set(locSetIn,'Visible','off')
            set(rotSetIn,'Visible','off')
            set(thickIn,'Visible','off')
            set(positionIn,'Visible','off')
            set(rotationIn,'Visible','off')
            set(htext1,'Visible','off')
            set(htext2,'Visible','on')
            set(htext3,'Visible','on')
            set(htext4,'Visible','off')
            set(htext5,'Visible','off')
            set(htext6,'Visible','off')
            set(htext7,'Visible','off')
            set(htext8,'Visible','off')
            set(htext8b,'Visible','off')
            set(htext9,'Visible','off')
            set(lblBright,'Visible','on')
            set(lblContrast,'Visible','on')
            set(lblThick,'Visible','off')
            set(lblPos,'Visible','off')
            set(lblRot,'Visible','off')
            set(jumpSetIn,'Visible','off')
            set(jumpIn,'Visible','off')
            set(deleteSetIn,'Visible','off')
            set(deleteIn,'Visible','off')
            set(defaultIn,'Visible','off')
            set(projIn,'Visible','off')
            set(doneIn,'Visible','off')
            set(clickIn,'Visible','off')
            set(dispAiIn,'Visible','off')
            set(doneBandIn,'Visible','on')
            set(redoBandIn,'Visible','on')
            set(drawDeleteBox1In,'Visible','on')
            if ct == 1
                set(drawDeleteBox2In,'Visible','on')
                set(ha2,'Units','Pixels','Position',figscale*[675 100 400 400],'Units','normalized')
                %circlePlot
            end
            set(processIn,'Visible','off')
            set(dispSmoothBandsIn,'Visible','off')
            set(dispInterpClicksIn,'Visible','off')
            set(insertSetIn,'Visible','off')
            set(insertIn,'Visible','off')
            set(eraseSetIn,'Visible','off')
            set(eraseIn,'Visible','off')
            set(flipBandsIn,'Visible','off')
            set(twistBandsIn,'Visible','off')
            set(swapBandsIn,'Visible','off')
            set(shiftBandsIn,'Visible','off')
            set(viewNotesIn,'Visible','off')
            set(editBreaksIn,'Visible','off')
            %set(filterEditIn,'Enable','off')
            set(hideNotesIn,'Visible','off')
            set(htextNotes,'Visible','off')
            if interpBandsPlotted == 1
                set(hideInterpIn,'Visible','on')
                set(showInterpIn,'Visible','off')
            end
            if smoothedBandsDrawn == 1
                set(filterEditIn,'Visible','on')
            else
                set(filterEditIn,'Visible','off')
            end
            set(filterEditOut,'Visible','off')
            %currentLimX = get(ha,'XLim');
            %currentLimY = get(ha,'YLim');
            set(zoomInIn,'Visible','off')
            set(zoomInOut,'Visible','off')
            set(panIn,'Visible','off')
            set(panOut,'Visible','off')
            set(zoomOutIn,'Visible','off')

        end


        function acceptRejectOff
            set(acceptButMoreProposedIn,'Visible','off')
            set(acceptButManualProposedIn,'Visible','off')
            set(acceptAndDoneProposedIn,'Visible','off')
            set(rejectAndAutoProposedIn,'Visible','off')
            set(rejectAndManualProposedIn,'Visible','off')
            if interpBandsPlotted == 1
                set(hideInterpIn,'Visible','on')
                set(showInterpIn,'Visible','off')
                set(bandsPlot,'Visible','on')
            end
        end

        function acceptRejectBackOn
            set(acceptButMoreProposedIn,'Visible','on')
            set(acceptButManualProposedIn,'Visible','on')
            set(acceptAndDoneProposedIn,'Visible','on')
            set(rejectAndAutoProposedIn,'Visible','on')
            set(rejectAndManualProposedIn,'Visible','on')
        end

        % Function to update display of image and intersections of bands
        function drawAndLabelBands
            if comparing
                dispSlab
                return
            end

            set(lblLoading,'Visible','on')
            pause(0.01)
            % Sparse or collinear views are flagged in Check bands, never deleted on redraw.

            if max(max(max(userBands)))>0
                totBands3 = find(max(max(userBands)));
                LDBdata = zeros(row,col,max(totBands3));
                for i4 = totBands3'
                    if max(max(userBands(:,:,i4)))>0
                        [r,c] = find(userBands(:,:,i4));
                        if ~isempty(r)
                            v = zeros(1,length(r));
                            for j2 = 1:length(r)
                                v(j2) = userBands(r(j2),c(j2),i4);
                            end
                            warning('off','all');
                            if numel(r)>=3 && rank([r(:)-r(1) c(:)-c(1)])==2
                                LDBdata(:,:,i4) = permute(round(griddata(r,c,v,rowMesh,colMesh)),[2,1,3]);
                            end
                            warning('on','all');
                        end
                    end
                end

                LDBdata(isnan(LDBdata)) = 0;
                ldbDraw = LDBdata;

                dispSlab
                pause(0.001)
                hold(ha,'on')
                xIntersect = NaN(max(totBands3),1);
                yIntersect = NaN(max(totBands3),1);
                for i4 = totBands3'
                    if max(max(userBands(:,:,i4)))>0
                        [r,c] = find(LDBdata(:,slab,i4));
                        hold(ha,'on')
                        if length(r)>0
                            if max(max(LDBdata(:,:,i4)))>0
                                xIntersect(i4) = median(r)*hpxS;
                                yIntersect(i4) = (LDBdata(round(median(r)),slab,i4)-layers)*-pxS;
                                text(ha,xIntersect(i4),yIntersect(i4),num2str(i4),'Color','yellow','Clipping','on');
                            end
                        end
                        hold(ha,'off')
                    end
                end
            else
                dispSlab
            end
            if smoothedBandsDrawn == 0
                set(dispSmoothBandsIn,'Visible','on')
                set(dispInterpClicksIn,'Visible','off')
            else
                set(dispSmoothBandsIn,'Visible','off')
                set(dispInterpClicksIn,'Visible','on')
            end
            %smoothedBandsDrawn = 0;
            set(lblLoading,'Visible','off')
        end


        function drawAndLabelSmoothedBands

            set(lblLoading,'Visible','on')
            pause(0.01)

            if max(max(max(userBands)))>0
                totBands3 = find(max(max(userBands)));
                LDBdata = zeros(row,col,length(userBands(1,1,1:max(totBands3))));
                band_filt4plot = zeros(size(LDBdata));
                surf_filt = h3;
                for i4 = totBands3'
                    if max(max(userBands(:,:,i4)))>0
                        [r,c] = find(userBands(:,:,i4));
                        if isempty(r)
                            break
                        end
                        v = zeros(1,length(r));
                        for j2 = 1:length(r)
                            v(j2) = userBands(r(j2),c(j2),i4);
                        end
                        warning('off','all');
                        if numel(r)>=3 && rank([r(:)-r(1) c(:)-c(1)])==2
                            LDBdata(:,:,i4) = permute(round(griddata(r,c,v,rowMesh,colMesh)),[2,1,3]);
                        end
                        warning('on','all');
                    end
                    band_filt4plot(:,:,i4) = nanconv(LDBdata(:,:,i4), surf_filt, 'nanout','edge');
                end

                LDBdata(isnan(LDBdata)) = 0;
                band_filt4plot(isnan(band_filt4plot)) = 0;

                ldbDraw = band_filt4plot;

                dispSlab
                set(bandsPlot,'Color',[1 0.65 0])
                pause(0.001)
                hold(ha,'on')
                xIntersect = NaN(max(totBands3),1);
                yIntersect = NaN(max(totBands3),1);
                for i4 = totBands3'
                    if max(max(userBands(:,:,i4)))>0
                        [r,c] = find(LDBdata(:,slab,i4));
                        hold(ha,'on')
                        if length(r)>0
                            if max(max(LDBdata(:,:,i4)))>0
                                xIntersect(i4) = median(r)*hpxS;
                                yIntersect(i4) = (LDBdata(round(median(r)),slab,i4)-layers)*-pxS;
                                text(ha,xIntersect(i4),yIntersect(i4),num2str(i4),'Color',[1 0.65 0],'Clipping','on');
                            end
                        end
                        hold(ha,'off')
                    end
                end
            else
                dispSlab
                set(bandsPlot,'Color','m')
            end
            if smoothedBandsDrawn == 0
                set(dispSmoothBandsIn,'Visible','on')
                set(dispInterpClicksIn,'Visible','off')
            else
                set(dispSmoothBandsIn,'Visible','off')
                set(dispInterpClicksIn,'Visible','on')
            end
            set(lblLoading,'Visible','off')
        end

        function drawAndLabelBandsXray
            if comparing
                dispSlab
                return
            end
            set(lblLoading,'Visible','on')
            pause(0.01)

            smoothed_on = 0;
            dispSlab
            pause(0.001)
            hold(ha,'on')
            totBands3 = find(max(userBands));
            xIntersect = NaN(max([0 totBands3(:).']),1);
            yIntersect = NaN(max([0 totBands3(:).']),1);
            for i4 = totBands3
                if max(max(userBands(:,i4)))>0
                    c = find(userBands(:,i4));
                    hold(ha,'on')
                    if length(c)>1
                        xIntersect(i4) = median(c)*hpxS;
                        interpLab = interp1(c,userBands(c,i4),round(median(c)));
                        text(ha,xIntersect(i4),interpLab*pxS,num2str(i4),'Color','y','Clipping','on');
                    end
                    hold(ha,'off')
                end
            end
            if smoothedBandsDrawn == 0
                set(dispSmoothBandsIn,'Visible','on')
                set(dispInterpClicksIn,'Visible','off')
            else
                set(dispSmoothBandsIn,'Visible','off')
                set(dispInterpClicksIn,'Visible','on')
            end
            set(lblLoading,'Visible','off')
        end

        function drawAndLabelSmoothedBandsXray
            set(lblLoading,'Visible','on')
            pause(0.01)

            smoothed_on = 1;
            totBands3 = find(max(userBands));
            LDBdata = zeros(col,max([0 totBands3(:).']));
            band_filt = NaN(size(LDBdata));
            h2d = sum(h3);
            h2mid = ceil(length(h3(:,1))/2);
            for i4 = totBands3
                if max(max(userBands(:,i4)))>0
                    c = find(userBands(:,i4));
                    if numel(c)<2, continue, end
                    this_band_interp = interp1(c,userBands(c,i4),min(c):max(c));

                    for i5 = min(c):max(c)
                        h2x = i5-h2mid:i5-h2mid+length(h2d)-1;
                        thisH2d = h2d;
                        thisH2d(h2x < min(c)) = [];
                        h2x(h2x < min(c)) = [];
                        thisH2d(h2x > max(c)) = [];
                        h2x(h2x > max(c)) = [];
                        h2x = h2x-min(c)+1;
                        thisH2d = thisH2d./sum(thisH2d);
                        band_filt(i5,i4) = sum(this_band_interp(h2x).*thisH2d);
                    end
                end
            end
            LDBdata = band_filt;

            dispSlab
            set(bandsPlot,'Color',[1 0.65 0])

            pause(0.001)
            hold(ha,'on')
            xIntersect = NaN(max([0 totBands3(:).']),1);
            yIntersect = NaN(max([0 totBands3(:).']),1);
            for i4 = totBands3
                if max(max(userBands(:,i4)))>0
                    c = find(LDBdata(:,i4));
                    hold(ha,'on')
                    if length(c)>0
                        if max(LDBdata(:,i4))>0
                            xIntersect(i4) = median(c)*hpxS;
                            yIntersect(i4) = (LDBdata(round(median(c)),i4))*pxS;
                            text(ha,xIntersect(i4),yIntersect(i4),num2str(i4),'Color',[1 0.65 0],'Clipping','on');
                        end
                    end
                    hold(ha,'off')
                end
            end
            if smoothedBandsDrawn == 0
                set(dispSmoothBandsIn,'Visible','on')
                set(dispInterpClicksIn,'Visible','off')
            else
                set(dispSmoothBandsIn,'Visible','off')
                set(dispInterpClicksIn,'Visible','on')
            end
            set(lblLoading,'Visible','off')
        end

        corePlot = [];
        bandsPlot = [];
        % Function to update display of image
        function dispSlab

            if haveLims == 0
                xs = [min([1:row].*hpxS),max([1:row].*hpxS)];
                ys = [min([1:layers].*pxS),max([1:layers].*pxS)];
            else
                ys = get(ha,'YLim');
                xs = get(ha,'XLim');
                %set(ha,'Visible','off')
                % ha_copy = uiaxes('Position',get(ha,'Position'));
                % xInds = round(xs(1)./hpxS):round(xs(2)./hpxS);
                % yInds = round(ys(1)./pxS):round(ys(2)./pxS);
                % xInds(xInds<1) = 1;
                % xInds(xInds>row) = row;
                % yInds(yInds<1) = 1;
                % yInds(yInds>layers) = layers;
                % corePlot2 = pcolor(ha_copy,xInds.*hpxS,yInds.*pxS,slabDraw(yInds,xInds));
                % set(ha_copy,'XLim',xs,'YLim',ys)
                % axis equal
                % if ct == 1
                %     set(corePlot2,'EdgeColor','none')
                %     set(corePlot2,'EdgeColor','interp')
                % end
                % set(ha_copy,'PlotBoxAspectRatio',[1 1 1])
                % set(ha_copy,'DataAspectRatio',[1 1 1])
                % set(ha_copy,'Colormap',colormap('bone'))
                % set(ha_copy,'CLim',contra);
                % drawnow
            end
            
            interpBandsPlotted = 0;
            set(lblLoading,'Visible','on')
            if ct == 1
                halfWidth = max(0,min([thick,slab-1,col-slab]));
                set(lblThick,'TooltipString',sprintf('Center span %.6g mm. Showing %d slices (%.6g mm including edges).', ...
                    2*halfWidth*hpxS,2*halfWidth+1,(2*halfWidth+1)*hpxS))
                slabDraw = coralViewSlab(X,x_ang_new,slab,halfWidth,proj);
            end
            if ct == 1
                xInds = round(xs(1)./hpxS):round(xs(2)./hpxS);
                yInds = round(ys(1)./pxS):round(ys(2)./pxS);
                xInds(xInds<1) = [];
                xInds(xInds>row) = [];
                yInds(yInds<1) = [];
                yInds(yInds>layers) = [];
                if numel(xInds)<2, xInds = 1:row; end
                if numel(yInds)<2, yInds = 1:layers; end
                %hold off
                %axis equal
                %if sum(get(ha,'DataAspectRatio')==[1,1,1])<3 || range(get(ha,'XLim')) ~= range(get(ha,'YLim'))
                    %set(ha,'DataAspectRatio',[1,1,1]);
                    axis(ha,'equal')
                %end
                %ha_copy = copyobj(ha,UserFig)
                corePlot = pcolor(ha,xInds.*hpxS,yInds.*pxS,slabDraw(yInds,xInds));
                ys = get(ha,'YLim');
                xs = get(ha,'XLim');
                coreLength = (layers) * pxS;
                haveLims = 1;
                xLeft  = xs(1);
                xRight = xs(2);
                zTop    = coreLength - ys(2);
                zBottom = coreLength - ys(1);
                y_mm = (slabPos);
                viewText = sprintf(['Rotation: %.1f deg | ' ...
                    'Y: %.3f mm | ' ...
                    'X (L-R): %.3f to %.3f mm | ' ...
                    'Z (T-B): %.3f to %.3f mm'], ...
                    x_ang, y_mm, xLeft, xRight, zTop, zBottom);
                set(ha,'YColor','white')
                ylabel('mm')
                xlabel('mm')
                scalebar = patch(ha,xs(1)+[range(xs)*0.05, range(xs)*0.05, range(xs)*0.05+scale_mm,...
                    range(xs)*0.05+scale_mm, range(xs)*0.05],...
                    ys(1)+[range(ys)*0.03, range(ys)*0.035, range(ys)*0.035,...
                    range(ys)*0.03, range(ys)*0.03],themeColor1,'EdgeColor','none');
                scalebar1 = patch(ha,xs(1)+[range(xs)*0.05, range(xs)*0.05, range(xs)*0.055,...
                    range(xs)*0.055, range(xs)*0.05],...
                    ys(1)+[range(ys)*0.02, range(ys)*0.045, range(ys)*0.045,...
                    range(ys)*0.02, range(ys)*0.02],themeColor1,'EdgeColor','none');
                scalebar2 = patch(ha,xs(1)+[range(xs)*0.045+scale_mm, range(xs)*0.045+scale_mm, range(xs)*0.05+scale_mm,...
                    range(xs)*0.05+scale_mm, range(xs)*0.045+scale_mm],...
                    ys(1)+[range(ys)*0.02, range(ys)*0.045, range(ys)*0.045,...
                    range(ys)*0.02, range(ys)*0.02],themeColor1,'EdgeColor','none');
                scaleText = text(ha,xs(1)+range(xs)*0.06+scale_mm,...
                    ys(1)+range(ys)*0.03,'10 mm','FontSize',fsize1-2+fsizeAdd,'FontWeight','bold',...
                    'Color',themeColor1,'VerticalAlignment','bottom');
            else
                corePlot = imagesc(ha,[1:col].*hpxS,[1:layers].*pxS,(slabDraw));
                ys = get(ha,'YLim');
                xs = get(ha,'XLim');
                scalebar = patch(ha,xs(1)+[range(xs)*0.05, range(xs)*0.05, range(xs)*0.05+scale_mm,...
                    range(xs)*0.05+scale_mm, range(xs)*0.05],...
                    ys(2)-[range(ys)*0.03, range(ys)*0.035, range(ys)*0.035,...
                    range(ys)*0.03, range(ys)*0.03],themeColor1,'EdgeColor','none');
                scalebar1 = patch(ha,xs(1)+[range(xs)*0.05, range(xs)*0.05, range(xs)*0.055,...
                    range(xs)*0.055, range(xs)*0.05],...
                    ys(2)-[range(ys)*0.02, range(ys)*0.045, range(ys)*0.045,...
                    range(ys)*0.02, range(ys)*0.02],themeColor1,'EdgeColor','none');
                scalebar2 = patch(ha,xs(1)+[range(xs)*0.045+scale_mm, range(xs)*0.045+scale_mm, range(xs)*0.05+scale_mm,...
                    range(xs)*0.05+scale_mm, range(xs)*0.045+scale_mm],...
                    ys(2)-[range(ys)*0.02, range(ys)*0.045, range(ys)*0.045,...
                    range(ys)*0.02, range(ys)*0.02],themeColor1,'EdgeColor','none');
                scaleText = text(ha,xs(1)+range(xs)*0.06+scale_mm,...
                    ys(2)-range(ys)*0.03,'10 mm','FontSize',fsize1-2+fsizeAdd,'FontWeight','bold',...
                    'Color',themeColor1,'VerticalAlignment','bottom');
            end

            if strcmp(sectionName,'')
                dispTitleName = coralName;
            else
                dispTitleName = [coralName,' ',sectionName];
            end
            dispTitleName0 = double(dispTitleName);
            idxUnderScore = find(dispTitleName0==95);
            if length(idxUnderScore)
                dispTitleName = [];
                idxUnderScore = [0, idxUnderScore];
                for jjj = 2:length(idxUnderScore)
                    dispTitleName = [dispTitleName, dispTitleName0(idxUnderScore(jjj-1)+1:idxUnderScore(jjj)-1),92, 95];
                end
                dispTitleName = char([dispTitleName, dispTitleName0(idxUnderScore(jjj)+1:end)]);
            else
                %dispTitleName = coralName;
            end
            
            title(dispTitleName,'Color',themeColor1)

            hold(ha,'on')
            if ~comparing
                band_lines = [NaN,NaN];
                counter = 1;
                if ct == 1
                    totBands3 = find(max(max(userBands)));
                else
                    totBands3 = find(max(userBands));
                end
                if ct == 1
                    for i4 = totBands3'
                        if max(max(userBands(:,:,i4)))>0
                            r = find(ldbDraw(:,slab,i4));
                            if length(r)>0
                                for i6 = 1:length(r)
                                    counter = counter+1;
                                    band_lines(counter,:) = [r(i6)*hpxS,(layers-ldbDraw(r(i6),slab,i4))*pxS];
                                end
                                band_lines(counter+1,:) = [NaN,NaN];
                                counter = counter+1;
                            end
                        end
                    end
                else
                    for i4 = totBands3
                        if max(userBands(:,i4))>0
                            if smoothed_on == 0
                                c = find(userBands(:,i4));
                                band_lines(counter+1:counter+length(c),:) = [c*hpxS,userBands(c,i4)*pxS];
                            else
                                c = find(LDBdata(:,i4));
                                band_lines(counter+1:counter+length(c),:) = [c*hpxS,LDBdata(c,i4)*pxS];
                            end
                            band_lines(counter+1+length(c),:) = [NaN,NaN];
                            counter = counter+length(c)+1;
                        end
                    end
                end
                band_lines(band_lines(:,2) > ys(2),:) = NaN;
                band_lines(band_lines(:,1) > xs(2),:) = NaN;
                band_lines(band_lines(:,2) < ys(1),:) = NaN;
                band_lines(band_lines(:,1) < xs(1),:) = NaN;
                bandsPlot = plot(ha,band_lines(:,1),band_lines(:,2),'-','Color','y');
                if length(band_lines)>2
                    interpBandsPlotted = 1;
                end
            end
            hold(ha,'off')

            if ct == 1
                set(corePlot,'EdgeColor','none')
                set(corePlot,'EdgeColor','interp')
            end
            set(ha,'PlotBoxAspectRatio',[1 1 1])
            set(ha,'DataAspectRatio',[1 1 1])
            set(ha,'Colormap',colormap('bone'))
            set(ha,'CLim',contra);

            drawnow
            %set(ha,'Visible','on')
            % if exist('ha_copy')
            %     delete(ha_copy)
            % end

            set(lblLoading,'Visible','off')
            if haveLims==1
                set(ha,'YLim',ys)
                set(ha,'XLim',xs)
            end
            if ~comparing && ~isempty(qcTools) && qcTools(2).Value
                refreshSupport()
            end
            if comparing
                observerView.refresh(slab,x_ang_new)
            end
            if ct == 1
                circlePlot
            end
        end

        % Function to display axial image
        function circlePlot

            %set(UserFig,'CurrentAxes',ha2);
            %axes(ha2)
            if j>1 && (max(max(temp_bands))>0 || max(max(max(userBands(:,:,j-1:j))))>0)

                if (max(max(temp_bands))>0 || max(max(userBands(:,:,j)))>0)
                    plot_bands = zeros(row,col,2);
                    plot_bands(:,:,1) = temp_bands;
                    plot_bands(:,:,2) = userBands(:,:,j);
                    these_user_bands = max(plot_bands,[],3);
                    title_num = num2str(j);
                    %coreSampLayer = round(median(these_user_bands(find(these_user_bands>0))));
                else
                    these_user_bands = userBands(:,:,j-1);
                    title_num = num2str(j-1);
                end
                coreSampLayer = round(median(these_user_bands(find(these_user_bands>0))));
                p_axial = pcolor(ha2,coralViewAxial(X,x_ang_new,max(1,layers-coreSampLayer))');
                title(ha2,sprintf('band %s',title_num),'Color',themeColor1);
                %set(ha2,'XLim',xs)
                [r_blue,c_blue] = find(these_user_bands>0);
                hold(ha2,'on')
                b_points = plot(ha2,r_blue,c_blue,'.','Color','y','MarkerSize',10);
                hold(ha2,'off')
            elseif j==1 && (max(max(temp_bands))>0 || max(max(max(userBands(:,:,j))))>0)
                plot_bands = zeros(row,col,2);
                plot_bands(:,:,1) = temp_bands;
                plot_bands(:,:,2) = userBands(:,:,j);
                these_user_bands = max(plot_bands,[],3);
                coreSampLayer = round(median(these_user_bands(find(these_user_bands>0))));
                p_axial = pcolor(ha2,coralViewAxial(X,x_ang_new,max(1,layers-coreSampLayer))');
                title(ha2,sprintf('band %s',num2str(j)),'Color',themeColor1);
                [r_blue,c_blue] = find(these_user_bands>0);
                hold(ha2,'on')
                b_points = plot(ha2,r_blue,c_blue,'.','Color','y','MarkerSize',10);
                hold(ha2,'off')
            else
                coreSampLayer = round(layers/2);
                p_axial = pcolor(ha2,coralViewAxial(X,x_ang_new,coreSampLayer)');
            end
            set(p_axial,'EdgeColor','none')
            set(p_axial,'EdgeColor','interp')
            set(ha2,'PlotBoxAspectRatio',[1 1 1])
            set(ha2,'DataAspectRatio',[1 1 1])
            set(ha2,'Colormap',colormap('bone'))
            set(ha2,'CLim',contra);

            filteredCore = imfilter(double(p_axial.CData).', h2, 'replicate');
            [co,ro] = coralAxialBounds(filteredCore);

            [val,loc] = max(ro);
            tops = [co(loc),ro(loc)];
            [val,loc] = min(ro);
            bottoms = [co(loc),ro(loc)];
            [val,loc] = max(co);
            rights = [co(loc),ro(loc)];
            [val,loc] = min(co);
            lefts = [co(loc),ro(loc)];

            offsets = mean([rights(1)-lefts(1),tops(2)-bottoms(2)])*0.15;
            set(ha2,'Xtick',[],'Ytick',[],'CLim',contra,'XLim',...
                round([lefts(1)-offsets rights(1)+offsets]),'YLim',round([bottoms(2)-offsets tops(2)+offsets]))
            plottedRadius = max(0,min([thick,slab-1,col-slab]))+0.5;
            our_box = [1,slab-plottedRadius; 1,slab+plottedRadius; row,slab+plottedRadius; ...
                row,slab-plottedRadius; 1,slab-plottedRadius];
            hold(ha2,'on')
            p_box = plot(ha2,our_box(:,1),our_box(:,2),'r-','LineWidth',1);
            circle_j = j;
            % circle plot
            rad = max([rights(1)-lefts(1),tops(2)-bottoms(2)])/1.7;
            this_center = [mean([rights(1),lefts(1)]),slab];
            these_angles = linspace(+pi/(180/x_ang_new), pi+pi/(180/x_ang_new), 500);
            arc_x = rad * cos(these_angles) + this_center(1);
            arc_y = rad * sin(these_angles) + this_center(2);
            p_arc = plot(ha2,arc_x,arc_y,'-','Color','m');
            ticks_set = [0,45,90,135,180];
            ticks_plot = ticks_set+x_ang_new;
            for i2 = 1:length(ticks_set)
                dummy_x = linspace(rad*cosd(ticks_plot(i2))+this_center(1),this_center(1),100);
                dummy_y = linspace(rad*sind(ticks_plot(i2))+this_center(2),this_center(2),100);
                p_degrees = plot(ha2,[dummy_x(1),dummy_x(7)],[dummy_y(1),dummy_y(7)],'k-','Color','m');
                t_degrees = text(ha2,dummy_x(14),dummy_y(14),num2str(ticks_set(length(ticks_set)+1-i2)),...
                    'FontSize',9,'Color','m','HorizontalAlignment','center','FontWeight','bold','FontName','Arial');
            end
            hold(ha2,'off')
            drawnow
        end

        function checkOut = checkDone

            checkOut = areWeDone;

        end


        currentYlim = [];
        currentXlim = [];

        interpBandsPlotted = 0;
        x = [];
        y = [];



        function click_Callback(source,eventdata)

            x1 = [];
            y1 = [];

            iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));
            iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));

            pause(0.02)

            clickingMode

            pause(0.02)

            % if interpBandsPlotted == 1
            %     set(hideInterpIn,'Visible','on')
            %     set(showInterpIn,'Visible','off')
            % end

            if strcmp(get(autoEnableIn,'Visible'),'on')
                isEnableVis = 1;
                set(autoEnableIn,'Visible','off')
            else
                isEnableVis = 0;
            end


            function mouse_click(src,eventData)
                % get coordinates of click
                coords = eventData.IntersectionPoint;
                if ~all(isfinite(coords(1:2))) || round(coords(1)/hpxS)<1 || ...
                        round(coords(1)/hpxS)>size(userBands,1) || round(coords(2)/pxS)<1 || ...
                        round(coords(2)/pxS)>layers-double(ct)
                    return
                end
                x1 = coords(1);
                y1 = coords(2);
                uiresume(UserFig)
            end

            pause(0.02)
            currentYlim = get(ha,'YLim');
            currentXlim = get(ha,'XLim');
            pause(0.02)

            hz.Enable = 'off';
            hp.Enable = 'off';

            %zoomPostCallback

            ha.InteractionOptions.ZoomSupported = "off";
            ha.InteractionOptions.PanSupported = "off";

            set(lblCheck,'Visible','off')
            set(lblDeleted,'Visible','off')

            areWeDone = 0;

            if ct == 1
                temp_bands = zeros(row,col);

            else
                temp_bands = zeros(1,col);

            end

            j = j+1;

            if ct && j>size(userBands,3)
                userBands(:,:,j) = 0;
                bandFrame = coralCommit(bandFrame,userBands,x_ang);
            end
            if ct == 1
                circlePlot
            end

            x = [];
            y = [];
            b = [];
            pointActions = [];
            pendingInk = gobjects(0);
            % The committed band array does not grow during a click loop.
            % Scan it once, preserving empty slots, then update only the counter.
            totBands = coreBandExtent(userBands,ct,totBands);
            b1 = 1;
            bands = 0;
            apply_auto = 1;

            add2circle = 0;
            hold(ha,'on')
            iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
            iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
            b1 = 1;

            set(drawDeleteBox1In,'Visible','off')
            set(UndoLastClickIn,'Visible','off')

            pause(0.02)

            while areWeDone == 0

                textClick = sprintf('Currently on band %s',num2str(round(j)));
                set(lblClick,'String',textClick)

                pause(0.01);
                if areWeDone == 1
                    set(lblClick,'String',' ')
                    break
                end

                if (length(~isnan(xIntersect))+length(find(xIntersect==0)))<1
                    newRot = 0;
                end

                x1 = []; y1 = [];
                pointsFromIntersect = 0;
                if ct == 1
                    if j <= length(xIntersect)
                        if newRot == 1 && isnan(xIntersect(j)) == 0 && xIntersect(j) ~= 0 && autoDetectionToggle == 1
                            % simulate click on band intersection
                            apply_auto = 1;
                            x1 = xIntersect(j);
                            y1 = yIntersect(j);
                            pointsFromIntersect = 1;
                            b1 = 1;
                            xIntersect(j) = NaN;
                            yIntersect(j) = NaN;
                        else
                            set(0, 'CurrentFigure', UserFig);
                            set(corePlot,'ButtonDownFcn',@mouse_click)
                            set(bandsPlot,'ButtonDownFcn',@mouse_click)
                            uiwait(UserFig);
                            set(corePlot,'ButtonDownFcn','')
                            set(bandsPlot,'ButtonDownFcn','')
                        end
                    else
                        set(0, 'CurrentFigure', UserFig);
                        set(corePlot,'ButtonDownFcn',@mouse_click)
                        set(bandsPlot,'ButtonDownFcn',@mouse_click)
                        uiwait(UserFig);
                        set(corePlot,'ButtonDownFcn','')
                        set(bandsPlot,'ButtonDownFcn','')
                    end
                else
                    set(0, 'CurrentFigure', UserFig);
                    set(corePlot,'ButtonDownFcn',@mouse_click)
                    set(bandsPlot,'ButtonDownFcn',@mouse_click)
                    uiwait(UserFig);
                    set(corePlot,'ButtonDownFcn','')
                    set(bandsPlot,'ButtonDownFcn','')
                end

                if add2circle == 0
                    iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));
                    iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));
                end

                if ct == 1
                    plotcirc = 1;
                end

                if apply_auto==1 && autoDetectionToggle == 1 && ~isempty(y1)
                    iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));
                    iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));
                    proposed_bands = bandDetection(x1,y1);
                    p_prop = plot(ha,proposed_bands(:,1).*hpxS,proposed_bands(:,2).*pxS,'mo');
                    breakLoop = 0;
                    continueAuto = 0;
                    acceptProposed = 0;
                    acceptRejectOn
                    set(calibrateProposedIn,'Visible','on')
                    while breakLoop == 0
                        pause(0.1)
                        apply_auto = 0;
                        if acceptProposed == 1
                            clickingMode
                            x1 = proposed_bands(:,1)'.*hpxS;
                            y1 = proposed_bands(:,2)'.*pxS;
                            plotcirc = 0;

                            try set(p_prop,'Visible','off')
                            catch
                            end
                            add2circle = 0;
                            if continueAuto == 1
                                breakLoop = 1;
                                apply_auto = 1;
                            elseif continueAuto == 0
                                breakLoop = 1;
                                apply_auto = 0;
                            end
                        end
                        if acceptProposed == 2
                            clickingMode
                            if pointsFromIntersect == 1
                                x1 = [];
                                y1 = [];
                            end
                            try set(p_prop,'Visible','off')
                            catch
                            end
                            if continueAuto == 1
                                breakLoop = 1;
                                apply_auto = 1;
                            elseif continueAuto == 0
                                breakLoop = 1;
                                apply_auto = 0;
                            end
                        end
                    end
                    set(calibrateProposedIn,'Visible','off')
                    breakLoop = 0;
                    acceptProposed = 0;
                totBands = max(totBands,j);
                    iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
                    iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
                    clearvars proposed_bands
                end
                acceptProposed = 0;

                if need2delete, dropInsideBox(), end

                if need2delete2 == 1
                    [ro,co] = find(userBands(:,:,j));
                    inAxial = @(ax,ay) ax>=area2delete2(1) & ax<=area2delete2(1)+area2delete2(3) & ...
                        ay>=area2delete2(2) & ay<=area2delete2(2)+area2delete2(4);
                    selected = inAxial(ro,co);
                    targets = sub2ind([row col],ro(selected),co(selected));
                    userBands(targets+(j-1)*row*col) = 0;
                    touched = false(size(x));
                    for cPending = max(1,slab-1):min(col,slab+1)
                        touched = touched | inAxial(round(x./hpxS),cPending);
                    end
                    need2delete2 = 0;
                    if ~isempty(roi2) && isvalid(roi2), delete(roi2), end
                    dropPending(touched)

                end

                recordPending()

                totBands = max(totBands,j);

                if areWeDone == 1
                    set(lblClick,'String',' ')
                    break
                end

                if ct == 1
                    if add2circle == 0
                        circlePlot
                        add2circle = 1;
                        iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
                        iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
                    else
                        hold(ha2,'on')
                        if length(x1)>0
                            plot(ha2,x1./hpxS,slab,'.','Color','y','MarkerSize',10);
                        end
                        hold(ha2,'off')
                    end
                else
                    iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
                    iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
                end
            end

            set(lblLoading,'Visible','on')
            iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'arrow'));
            iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'arrow'));
            if oops == 0
                %[xSort,idx] = sort(x);
                %ySort = y(idx);
                % hold(ha,'on')
                % plot(ha,xSort,ySort,'-','Color','white')
                % delete(findobj(ha, 'type', 'Scatter'));
                % hold(ha,'off')
                % drawnow
                textClick = sprintf('Next band will be band %s',num2str(round(j+1)));
                set(lblClick,'String',textClick)

                if ct == 1
                    [ro, co] = find(temp_bands);
                    for i2 = 1:length(ro)
                        userBands(ro(i2),co(i2),j) = temp_bands(ro(i2),co(i2));
                    end
                    temp_bands = zeros(row,col);

                else
                    userBands(:,j) = temp_bands;
                    temp_bands = zeros(1,col);

                end

                % keep track of how many bands identified for whole core
                totBands = max([totBands,j]);
                checkpointAfterClick()

                updateBandLines
                set(lblLoading,'Visible','off')
                % hold(ha,'on')
                % if ~isempty(x)
                %     text(x(1),y(1),num2str(j),'Color','white','Clipping','on')
                % end
                % hold(ha,'off')

            else
                hold(ha,'on')
                oops = 0;
                plot(ha,x,y,'yx','markersize',15)
                hold(ha,'off')
                drawnow
                j = j-1;
                if smoothedBandsDrawn == 0
                    drawAndLabelBands
                else
                    drawAndLabelSmoothedBands
                end
                click_Callback
            end
            set(lblLoading,'Visible','off')
            defaultMode
            %ha.InteractionOptions.ZoomSupported = "on";
            %ha.InteractionOptions.PanSupported = "on";
            set(UndoLastClickIn,'Visible','off')
            set(drawDeleteBox1In,'Visible','off')
            if isEnableVis == 1
                set(autoEnableIn,'Visible','on')
            end

        end

        function clickXray_Callback(source,eventdata)

            x1 = [];
            y1 = [];

            iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));
            iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));

            pause(0.01)

            clickingMode

            pause(0.01)

            if strcmp(get(autoEnableIn,'Visible'),'on')
                isEnableVis = 1;
                set(autoEnableIn,'Visible','off')
            else
                isEnableVis = 0;
            end

            if interpBandsPlotted == 1
                set(hideInterpIn,'Visible','on')
                set(showInterpIn,'Visible','off')
            end

            function mouse_click(src,eventData)
                % get coordinates of click
                coords = eventData.IntersectionPoint;
                if ~all(isfinite(coords(1:2))) || round(coords(1)/hpxS)<1 || ...
                        round(coords(1)/hpxS)>size(userBands,1) || round(coords(2)/pxS)<1 || ...
                        round(coords(2)/pxS)>layers-double(ct)
                    return
                end
                x1 = coords(1);
                y1 = coords(2);
                uiresume(UserFig)
            end

            pause(0.01)
            currentYlim = get(ha,'YLim');
            currentXlim = get(ha,'XLim');
            pause(0.01)

            hz.Enable = 'off';
            hp.Enable = 'off';

            ha.InteractionOptions.ZoomSupported = "off";
            ha.InteractionOptions.PanSupported = "off";

            set(lblCheck,'Visible','off')
            set(lblDeleted,'Visible','off')

            areWeDone = 0;

            j = j+1;

            x = [];
            y = [];
            b = [];
            pointActions = [];
            pendingInk = gobjects(0);
            % The committed band array does not grow during a click loop.
            % Scan it once, preserving empty slots, then update only the counter.
            totBands = coreBandExtent(userBands,ct,totBands);
            apply_auto = 1;

            hold(ha,'on')
            iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
            iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
            b1 = 1;

            pause(0.01)

            while areWeDone == 0

                if areWeDone == 1
                    set(lblClick,'String',' ')
                    break
                end

                textClick = sprintf('Currently on band %s',num2str(round(j)));
                set(lblClick,'String',textClick)

                x1 = []; y1 = [];
                set(0, 'CurrentFigure', UserFig);
                set(corePlot,'ButtonDownFcn',@mouse_click)
                set(bandsPlot,'ButtonDownFcn',@mouse_click)
                uiwait(UserFig);
                set(corePlot,'ButtonDownFcn','')
                set(bandsPlot,'ButtonDownFcn','')

                if apply_auto==1 && autoDetectionToggle == 1 && ~isempty(y1)
                    iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));
                    iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'watch'));
                    proposed_bands = bandDetection(x1,y1);
                    p_prop = plot(ha,proposed_bands(:,1).*hpxS,proposed_bands(:,2).*pxS,'mo');
                    breakLoop = 0;
                    continueAuto = 0;
                    acceptProposed = 0;
                    acceptRejectOn
                    set(calibrateProposedIn,'Visible','on')
                    while breakLoop == 0
                        pause(0.1)
                        apply_auto = 0;
                        if acceptProposed == 1
                            clickingMode
                            x1 = proposed_bands(:,1)'.*hpxS;
                            y1 = proposed_bands(:,2)'.*pxS;

                            try set(p_prop,'Visible','off')
                            catch
                            end


                            if continueAuto == 1
                                breakLoop = 1;
                                apply_auto = 1;
                            elseif continueAuto == 0
                                breakLoop = 1;
                                apply_auto = 0;
                            end
                        end
                        if acceptProposed == 2
                            clickingMode
                            try set(p_prop,'Visible','off')
                            catch
                            end
                            if continueAuto == 1
                                breakLoop = 1;
                                apply_auto = 1;
                            elseif continueAuto == 0
                                breakLoop = 1;
                                apply_auto = 0;
                            end
                        end
                    end
                    set(calibrateProposedIn,'Visible','off')

                    acceptProposed = 0;

                totBands = max(totBands,j);

                    iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
                    iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
                    clearvars proposed_bands
                end
                acceptProposed = 0;

                if need2delete, dropInsideBox(), end
                recordPending()

                totBands = max(totBands,j);

                iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));
                iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'custom', 'PointerShapeCData', band_pointer, 'PointerShapeHotSpot', band_pointer_hotspot));

            end

            set(lblLoading,'Visible','on')
            iptSetPointerBehavior(corePlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'arrow'));
            iptSetPointerBehavior(bandsPlot, @(UserFig, currentPoint)set(UserFig, 'Pointer', 'arrow'));
            if oops == 0
                [xSort,idx] = sort(x);
                ySort = y(idx);
                %hold(ha,'on')
                %plot(ha,xSort,ySort,'-','Color','white')
                %hold(ha,'off')
                %drawnow
                
                textClick = sprintf('Next band will be band %s',num2str(round(j+1)));
                set(lblClick,'String',textClick)

                if isempty(x)
                    if j>size(userBands,2), userBands(:,j) = 0; end
                else
                    userBands(round(x/hpxS),j) = round(y/pxS);
                end
                totBands = max([totBands,j]);
                checkpointAfterClick()

                updateBandLines
                
                set(lblLoading,'Visible','off')
                %hold(ha,'on')
                %text(x(1),y(1),num2str(j),'Color','white','Clipping','on')
                %hold(ha,'off')

            else
                hold(ha,'on')
                oops = 0;
                plot(ha,x,y,'yx','markersize',15)
                hold(ha,'off')
                j = j-1;
                clickXray_Callback
            end
            set(lblLoading,'Visible','off')
            defaultMode
            %ha.InteractionOptions.ZoomSupported = "on";
            %ha.InteractionOptions.PanSupported = "on";
            set(UndoLastClickIn,'Visible','off')
            if isEnableVis == 1
                set(autoEnableIn,'Visible','on')
            end
        end

        processPanel = [];
        viewerControls = gobjects(0,1);
        resumePan = false;
        resumeZoom = false;
        submitting = false;
        finishIn = [];
        requestNotesAgain = [];
        goBackIn = [];
        deletePrevOutputs = [];
        makeLiPDIn = [];

        requestYearAgain = [];
        topBandYearIn = [];
        process_notesIn = [];
        confidenceBands = [];
        notes_entered = [];
        inputTopYear = [];
        function showProcessForm()
            % Keep the live scan, overlays, band cursor and camera intact.
            % The processing panel leaves the Quit controls at the top accessible.
            resumePan = strcmp(panOut.Visible,'on');
            resumeZoom = strcmp(zoomInOut.Visible,'on');
            if resumePan, pan(ha,'off'); end
            if resumeZoom, zoom(ha,'off'); end
            candidates = UserFig.Children;
            keep = false(size(candidates));
            for iiForm = 1:numel(candidates)
                objForm = candidates(iiForm);
                keep(iiForm) = ~isequal(objForm,QuitIn) && ~isequal(objForm,QuitConfirmIn) && ...
                    ~isequal(objForm,QuitCancelIn) && strcmp(objForm.Visible,'on');
            end
            viewerControls = candidates(keep);
            set(viewerControls,'Visible','off')
            processPanel.Visible = 'on';
        end

        function process_Callback(~,~)
            if comparing || submitting, return, end
            haveForm = ~isempty(processPanel) && isgraphics(processPanel);
            if haveForm && strcmp(processPanel.Visible,'on'), return, end
            if ~checkBands(true), return, end
            % Check and save every time, including after further band edits.
            % The first network operation is deferred until the user submits.
            saveBandMap()
            if haveForm
                showProcessForm()
                return
            end
            processPanel = uipanel(UserFig,'Units','normalized','Position',[0 0 1 .95], ...
                'BackgroundColor','k','BorderType','none','Visible','off','Tag','CoralProcessForm');
            if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
                confidenceBands = uiknob(processPanel,'Limits',[0 10],...
                    'Position',figscale*[600,650,60,60],'FontSize',coralWinSize(fsize1-2+fsizeAdd,11,figscale),'FontName','Arial',...
                    'FontColor',[1 1 1],'Value',0.001);
            else
                confidenceBands = uicontrol(processPanel,'Style','slider',...
                    'Position',figscale*[600,650,200,20],'Units','normalized',...
                    'Min', 0,'Max', 10,'Value', 0.001);
            end
            confidenceEntry = coralConfidenceEntry(processPanel,confidenceBands,figscale,themeColor1);

            coralUi(@uicontrol,figscale,14,processPanel,'Style','text','String',...
                {'Rate your confidence in identifying bands';'(0 = lowest / 10 = highest)'},...
                'Position',figscale*[200 650 350 40],'BackgroundColor','none','ForeGroundColor',themeColor1,...
                'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Units','normalized');

            this_year = collectionYear;
            try this_month = datestr(datetime(1,collectionMonth,1),'mmmm');
            catch
                this_month = '';
            end

            if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
                coralUi(@uicontrol,figscale,14,processPanel,'Style','text','String',...
                    {'Please enter any notes to save'; 'with the output file'},...
                    'Position',figscale*[200 510 300 40],'BackgroundColor','none','ForeGroundColor',themeColor1,...
                    'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Units','normalized');
            end

            coralUi(@uicontrol,figscale,14,processPanel,'Style','text','String',...
                sprintf('Core %s was collected in %s %s.\nPlease estimate the calendar year of your first band:',coralName,this_month,num2str(this_year)),...
                'Visible','on','Position',figscale*[560,510,400,60],'Units','normalized',...
                'BackgroundColor','none','ForeGroundColor',themeColor1,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial');

            topBandYearIn = coralUi(@uicontrol,figscale,[13 710 480 100 25],processPanel,'Style','Edit','Visible','on',...
                'Position',figscale*[700,480,100,25],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial',...
                'Callback',@topBandYear);

            function topBandYear(~,~)
                requestYearAgain.Visible = 'off';
            end

            if ct && ~comparing
                coralUi(@uicontrol,figscale,15,processPanel,'Style','pushbutton',...
                    'String','Preview core mapping','Tag','CoralMapPreview',...
                    'Position',figscale*[610 365 300 40],'Units','normalized',...
                    'BackgroundColor',themeColor1,'ForegroundColor','k',...
                    'FontName','Arial','FontSize',fsize1,'Callback',@inspectMapping);
                filterCaption=coralUi(@uicontrol,figscale,14,processPanel,'Style','text',...
                    'String',mappingCaption(),'Tag','CoralMapSettings',...
                    'Position',figscale*[545 306 430 50],'Units','normalized',...
                    'BackgroundColor','k','ForegroundColor',themeColor2,...
                    'FontName','Arial','FontSize',fsize1-1);
            end

            function label=mappingCaption()
                if isequal(mapMM,coralMapDefaults(gen))
                    kind='Genus preset';
                else
                    kind='Custom filter';
                end
                label={kind;sprintf('Width %.6g mm    /    Std. dev. %.6g mm',mapMM(1),mapMM(2))};
            end

            function inspectMapping(~,~)
                if submitting || comparing || ~ct || ~isgraphics(processPanel) || ...
                        ~strcmp(processPanel.Visible,'on'), return, end
                try
                    regional=coralMapRegional(dataOwner,currentRegion,HU2dens);
                    [trial,applied]=coralMapPreview(X,hpxS,pxS,gen,mapMM,regional);
                catch previewFailure
                    if isgraphics(UserFig)
                        warning('CoralCT:Preview','Could not open the preview (%s).',previewFailure.identifier)
                        uialert(UserFig,'Could not open the mapping preview. The current filter is unchanged.','Core mapping')
                    end
                    return
                end
                if ~applied || submitting || ~isgraphics(processPanel) || ...
                        ~strcmp(processPanel.Visible,'on') || isequal(trial,mapMM), return, end
                % The process form already created a checkpoint. Update that
                % same map locally so the uploaded MAT and CSV will agree.
                lastMM=mapMM;
                mapMM=trial;
                try
                    saveBandMap()
                catch saveFailure
                    mapMM=lastMM;
                    warning('CoralCT:PreviewSave','Cannot save mapping settings (%s).',saveFailure.identifier)
                    uialert(UserFig,'Could not save the local band map. Your previous filter remains active.','Core mapping')
                    return
                end
                filterCaption.String=mappingCaption();
                overRideNotes=0;
                requestNotesAgain.Visible='off';
                finishIn.String='Send outputs to CoralCache server';
            end
            goBackIn = coralUi(@uicontrol,figscale,14,processPanel,'Style','pushbutton',...
                'String',{'Go back'},'Visible','on',...
                'Position',figscale*[850,710,150,30],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],...
                'FontSize',fsize1,'FontName','Arial','Callback',@goBack);

            function goBack(~,~)
                if submitting || ~isgraphics(processPanel) || ~strcmp(processPanel.Visible,'on'), return, end
                % Keep notes, confidence and year as drafts. Never carry over a
                % confirmation to overwrite outputs or to submit without notes.
                overRideNotes = 0;
                requestNotesAgain.Visible = 'off';
                requestYearAgain.Visible = 'off';
                finishIn.String = 'Send outputs to CoralCache server';
                deletePrevOutputs.Value = false;
                processPanel.Visible = 'off';
                set(viewerControls(isgraphics(viewerControls)),'Visible','on')
                viewerControls = gobjects(0,1);
                if resumePan, pan(ha,'on'); end
                if resumeZoom, zoom(ha,'on'); end
                drawnow nocallbacks
            end

            notes_entered = 0;

            if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
                process_notesIn = coralUi(@uitextarea,figscale,14,processPanel,'Position',figscale*[200 200 300 300],...
                    'ValueChangedFcn',@(textarea,event) textEntered(textarea));
            else
                process_notesIn.Value = cell(1);
                process_notesIn.Value{1} = 'none';
            end

            function textEntered(textarea)
                notes_entered = any(strlength(strtrim(string(textarea.Value)))>0);
                overRideNotes = 0;
                requestNotesAgain.Visible = 'off';
                finishIn.String = 'Send outputs to CoralCache server';
            end

            finishIn = coralUi(@uicontrol,figscale,15,processPanel,'Style','pushbutton',...
                'String',{'Send outputs to CoralCache server'},'Visible','on',...
                'Position',figscale*[400,100,350,40],'Units','normalized','BackgroundColor',[0.61,0.86,0.57],....
                'ForegroundColor',[0,0,0],'FontSize',fsize1,'FontName','Arial','Callback',@finish_fun);

            requestYearAgain = coralUi(@uicontrol,figscale,13,processPanel,'Style','text','String',...
                'Please estimate the top calendar year in YYYY format',...
                'Visible','off','Position',figscale*[375,150,400,25],'Units','normalized',...
                'ForegroundColor',themeColor2,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial',...
                'BackgroundColor',[0 0 0]);

            requestNotesAgain = coralUi(@uicontrol,figscale,[13 375 74 400 23],processPanel,'Style','text','String',...
                'Are you sure you do not want to enter any notes?',...
                'Visible','off','Position',figscale*[375,70,400,25],'Units','normalized',...
                'ForegroundColor',themeColor2,'FontSize',fsize1-2+fsizeAdd,'FontName','Arial',...
                'BackgroundColor',[0 0 0]);

            deletePrevOutputs = coralUi(@uicheckbox,figscale,[13 420 16 310 24],processPanel,'Text','Delete your previous output files',...
                'Value',0,'Position',figscale*[420,30,250,25],...
                'FontSize',fsize1,'FontName','Arial','FontColor',themeColor2);

            makeLiPDIn = coralUi(@uicheckbox,figscale,[13 420 46 310 24],processPanel,'Text','Create LiPD file',...
                'Value',0,'Position',figscale*[420,60,250,25],'Visible','off',...
                'FontSize',fsize1,'FontName','Arial','FontColor',themeColor2);

            this_bib0 = '';
            this_bib0 = coralDir.textdata{dirRow,10};
            if coralOwner(coralDir,dirRow,saveFileName,admin) && length(this_bib0)>3
                set(makeLiPDIn,'Visible','on')
            end

            inputTopYear = 0;
            overRideNotes = 0;
            function finish_fun(~,~)
                if submitting || ~isgraphics(processPanel) || ~strcmp(processPanel.Visible,'on'), return, end
                if ~confidenceEntry.UserData, return, end  % Invalid score text
                inputTopYear = str2double(strtrim(topBandYearIn.String));
                if ~isscalar(inputTopYear) || ~isfinite(inputTopYear) || ~isreal(inputTopYear) ...
                        || inputTopYear~=fix(inputTopYear)
                    requestYearAgain.Visible = 'on';
                    return
                end
                requestYearAgain.Visible = 'off';
                if notes_entered~=1 && overRideNotes~=1
                    requestNotesAgain.Visible = 'on';
                    finishIn.String = 'Press again to proceed';
                    overRideNotes = 1;
                    return
                end
                finishProcess()
            end
            showProcessForm()
        end

        function finishProcess
            % Commit only after the form is submitted. A connection failure
            % still permits a retry or a return to the very same editor.
            submitting = true;
            set([finishIn goBackIn],'Enable','off')
            finishIn.String = 'Connecting to CoralCache...';
            drawnow nocallbacks
            maskedSites=[];maskedValues=[];
            savedProgress=p1; savedProgressAxes=ha3; savedLDB=LDBdata;
            savedCount=totBands; savedIntervals=totBands2;
            submitWarnings=warning; restoreSubmitWarnings=onCleanup(@()warning(submitWarnings));
            setappdata(UserFig,'CoralBusy',true)
            busySubmission=onCleanup(@()coralFreeBusy(UserFig));
            priorAngle=x_ang; priorNewAngle=x_ang_new;
            priorBands=userBands; priorFrame=bandFrame;
            submitStep='check access';
            submittingDone=false; growthID=0;
            try
                requireScanAccess(coralName,sectionName);
                assert(isfile(fullfile(fileOpen,[name2search '.mat'])),'CoralCT:MissingMap','Missing local checkpoint.')
                submitStep='calculate growth';
                processPanel.Visible='off';
            set(lblLoading,'Visible','on')
            drawnow nocallbacks
            %if ct == 1
                ha3 = uiaxes(UserFig,'Units','Pixels','Position',[figscale*200,figscale*160,500,figscale*50],'Units','normalized','Visible','off');
                ha3.InteractionOptions.DatatipsSupported = 'off';
                ha3.InteractionOptions.ZoomSupported = "off";
                ha3.InteractionOptions.PanSupported = "off";
                ha3.Toolbar.Visible = 'off';
                hold(ha3,'on')
                set(ha3,'Xtick',[],'YTick',[],'XLim',[0 1],'YLim',[0 1])
                processingGrowth = 1;
            %end

            if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
                if ct == 1
                    set(lblLoading,'BackGroundColor','k','Visible','off')
                    set (ha3,'Units','Pixels','Position',[figscale*300,figscale*30,500,figscale*50],'Units','normalized')
                end
                dispVid = coralLoadingMovie(UserFig,resourceRoot,'analysis',ct,figscale);
                set(UserFig,'Color','k')

            end

            pause(0.001)

            if ct == 1
                
                % Use exactly the same unrotated geometry that passed the checks.
                set(ha3,'Visible','on')
                userBands = coralRaster(bandFrame,0);
                bandFrame = [];
                x_ang = 0;
                x_ang_new = 0;

                if isinteger(userBands), userBands = double(userBands); end
                userBands(userBands==0) = NaN;
                userBands = layers-userBands;
                userBands(isnan(userBands)) = 0;

                ctStageTime = tic;
                mapKernel=coralMapKernel(gen,hpxS,mapMM);
                [maskedSites,maskedValues]=buildCore(mapKernel);
                ctMapSeconds = toc(ctStageTime);
                try
                    ctStageTime = tic;
                    extension_rate
                    ctExtensionSeconds = toc(ctStageTime);
                    ctStageTime = tic;

                    % average density between bands (all voxels between the bands)
                    densityBetweenBands
                    ctDensitySeconds = toc(ctStageTime);

                    extension(breaksBands,:) = [];
                    densityTotal(breaksBands) = [];

                catch growthFailure
                    rethrow(growthFailure)
                end

            else

                if isinteger(userBands), userBands = double(userBands); end
                userBands(userBands==0) = NaN;
                userBands = layers-userBands;
                userBands(isnan(userBands)) = 0;

                try
                extension_rate_Xray
                densityBetweenBandsXray
                densityTotal = (densityTotal-HU2dens(2))/HU2dens(1);
                extension(breaksBands,:) = [];
                densityTotal(breaksBands) = [];
                catch growthFailure
                    rethrow(growthFailure)
                end
            end

            % Annual density is the last measured percentage, not the last
            % operation. Replace the movie and bar with an explicit phase.
            delete(ha3)
            set(lblLoading,'Visible','off')
            if strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')
                delete(dispVid)
            end
            set(UserFig,'Color',themeColor2)
            finishLabel=coralUi(@uicontrol,figscale,18,UserFig,'Style','text',...
                'Tag','CoralFinishStatus','Units','normalized','Position',[.05 .39 .90 .16],...
                'BackgroundColor',themeColor2,'ForegroundColor',themeColor3,...
                'FontName','Arial','FontSize',fsize1+2,'HorizontalAlignment','center');
            closeStatus=onCleanup(@()delete(finishLabel(isgraphics(finishLabel))));
            reportStatus=@(message)coralSubmissionMessage(finishLabel,message);
            reportStatus('Finishing annual growth calculations...')
            % retain only central 90% of extensions
            for iii = 1:length(extension(:,1))
                checkNaNs = find(~isnan(extension(iii,:)));
                if isempty(checkNaNs), continue, end
                q1 = quantile(extension(iii,checkNaNs),0.05);
                q2 = quantile(extension(iii,checkNaNs),0.95);
                extension(iii,checkNaNs(extension(iii,checkNaNs)<q1 | extension(iii,checkNaNs)>q2)) = NaN;
            end

            densityTotal = flipud(densityTotal);
            travelTotal = flipud(nanmean(extension,2));
            travelTotal_std = flipud(nanstd(extension,[],2));
            calcifTotal = densityTotal.*travelTotal;
            calcifTotal_std = densityTotal.*travelTotal_std;
            HUmean = densityTotal*HU2dens(1)+HU2dens(2);

            if ct == 1
                % Compute volume and density
                reportStatus('Calculating whole-core volume and density...')
                ctStageTime = tic;
                volumeDensity
                fprintf(['CoralCT local processing (seconds)   Mapping %.2f   Extension %.2f' ...
                    '   Annual density %.2f   Volume and whole-core density %.2f\n'], ...
                    ctMapSeconds,ctExtensionSeconds,ctDensitySeconds,toc(ctStageTime));
                processingGrowth = 0;
            end


            ctOrXray = 'CT';
            if ct == 0
                ctOrXray = 'Xray';
                volume = NaN;
                densityWholeCore = NaN;
            end

            my_score = 'N/A';
            processingGrowth=0;
            submitStep='write results locally';
            txDirectory=newLoginStage(tempdir);
            txRelease=onCleanup(@()removeLoginStage(txDirectory));
            if sampleScores
                reportStatus('Retrieving your agreement score from CoralCache...')
                try
                    mget(cache1,'user_agreement_scores.csv',txDirectory)
                    scoreTable=coralReadTable(fullfile(txDirectory,'user_agreement_scores.csv'),2);
                    scoreRow=find(strcmp(scoreTable(:,1),saveFileName),1);
                    if ~isempty(scoreRow), my_score=scoreTable{scoreRow,2};end
                catch
                end
            end
            reportStatus('Writing and checking the growth CSV...')
            this_cite=coralDir.textdata{dirRow,8};
            this_acknowledge=coralDir.textdata{dirRow,9};
            this_bib=coralDir.textdata{dirRow,10};

            this_year = collectionYear;
            try this_month = datestr(datetime(1,collectionMonth,1),'mmmm');
            catch
                this_month = '';
            end

            % create LiPD
            outputDate=datestr(now,'dd-mmm-yyyy');
            % Keep the log date free of revision letters. Choose the final
            % filename from a fresh listing of this authorized section.
            growthFile=fullfile(txDirectory,'growth.csv');
            growthID=fopen(growthFile,'w');
            assert(growthID>=0,'CoralCT:Disk','Cannot write output.')
            % print column headers
            fprintf(growthID,'%s\n',strcat(['Using bands defined by ',saveName]));
            % Keep the first 13 fields, annual table and X-ray output intact.
            mapLabels=''; mapValues='';
            if ct
                mapLabels='Core mapping filter width (mm),Core mapping filter std dev (mm),';
                mapValues=sprintf(', %.15g, %.15g',mapMM(1),mapMM(2));
            end
            fprintf(growthID,'%s\n',['name,','whole-core mean density (g cm^-3),','whole-core mean HU,','volume (cm^3),','number of images,','horizontal pixel spacing (mm),','vertical pixel spacing (mm),','confidence rating,','CT or Xray,','CoralCT version,','Bands filter width (mm),','Bands filter std dev (mm),','Inter-observer agreement score,',mapLabels]);
            versionTextPrint = strcat(num2str(floor(CoralCTversion*10)/10),'.',num2str(round((CoralCTversion-floor(CoralCTversion*10)/10)*100)));
            fprintf(growthID, '%s\n',  strcat(coralName,...
                ', ',num2str(densityWholeCore),', ',num2str(densityWholeCore*HU2dens(1)+HU2dens(2)),...
                ', ',num2str(volume),', ',num2str(layers),', ',num2str(hpxS),', ',num2str(pxS),', ',num2str(confidenceBands.Value),', ',ctOrXray,', ',versionTextPrint,...
                ', ',num2str(h3_width/10), ', ',num2str(h3_std/10), ', ',my_score,mapValues));
            if notes_entered == 1
                fprintf(growthID,'%s',strcat('Processing notes:',', ',process_notesIn.Value{1}));
                if length(process_notesIn.Value) > 1
                    for jj = 2:length(process_notesIn.Value)
                        fprintf(growthID,'; %s',process_notesIn.Value{jj});
                    end
                end
            else
                fprintf(growthID,'%s',strcat('Processing notes: none'));
            end
            check_notes = double(coralDir.textdata{dirRow,7});
            brks = find(check_notes==36);
            if length(brks>0)
                theseNotes = cell(length(brks)+1,1);
                lastPlace = 1;
                for ic = 1:length(brks)
                    theseNotes{ic} = char(check_notes(lastPlace:brks(ic)-1));
                    lastPlace = brks(ic)+1;
                end
                theseNotes{ic+1} = char(check_notes(lastPlace:end));
            else
                theseNotes = cell(1);
                theseNotes{1} = char(check_notes);
            end
            if length(theseNotes) == 1
                fprintf(growthID,'\n%s',strcat('Additional notes:',', ',theseNotes{1}));
            else
                fprintf(growthID,'\n%s',strcat('Additional notes:'));
                for ic = 1:length(theseNotes)
                    fprintf(growthID,'\n%s',strcat(theseNotes{ic}));
                end
            end
            if ~strcmp(this_cite,'')
                fprintf(growthID,'\n%s',strcat('Citation:',', ',this_cite));
            end
            if ~strcmp(this_acknowledge,'')
                fprintf(growthID,'\n%s',strcat('Acknowledgement:',', ',this_acknowledge));
            end
            fprintf(growthID,'\n\n%s\n','Top of Core');
            fprintf(growthID,'%s\n',strcat('band',', ','Estimated year',', ','Hounsfield Units',', ','Density (g cm^-3)',', ',...
                'Extension (cm)',', ','Extension standard deviation (cm)',', ','Calcification (g cm^-2 yr^-1)',...
                ', ','Calcification standard deviation (g cm^-2 yr^-1)'));
            for iY = length(densityTotal):-1:1
                fprintf(growthID,'%s\n', strcat(num2str(length(densityTotal)-iY+1),', ',...
                    num2str(inputTopYear +1 - (length(densityTotal)-iY+1)),', ',...
                    num2str(HUmean(iY)),', ',...
                    num2str(densityTotal(iY)),', ',...
                    num2str(travelTotal(iY)/10),', ',...
                    num2str(travelTotal_std(iY)/10),', ',...
                    num2str(calcifTotal(iY)/10),', ',...
                    num2str(calcifTotal_std(iY)/10)));
            end
            fprintf(growthID,'%s\n','Bottom of Core');
            fprintf(growthID,'%s\n',' ');
            fprintf(growthID,'%s\n',' ');
            [~,writeError]=ferror(growthID);
            closeError=fclose(growthID); growthID=0;
            assert(~writeError && closeError==0,'CoralCT:Disk','Could not finish writing output.')
            coralAnnualRows(growthFile);
            submitStep='verify map and growth upload';
            reportStatus('Checking access and connecting to CoralCache...')
            requireScanAccess(coralName,sectionName);
            resultNet=coralSectionNet(coralDir,dirRow);
            releaseNet=onCleanup(@()coralCloseRemote(resultNet));
            reportStatus('Checking previous results on CoralCache...')
            priorOutputs=coralPublishGrowth(resultNet,fullfile(fileOpen,[name2search '.mat']), ...
                growthFile,saveFileName,outputDate,reportStatus);
            submittingDone=true;
            reportIssues={};
            if deletePrevOutputs.Value && ~isempty(priorOutputs) && ...
                    coralConfirmCleanup(numel(priorOutputs),coralName,sectionName,saveFileName)
                try
                    reportStatus('Results uploaded. Backing up and removing previous outputs...')
                    destinationHistory=fullfile(fileOpen,'CoralCT_recovery');
                    if ~isfolder(destinationHistory), mkdir(destinationHistory); end
                    historyThisRun=tempname(destinationHistory);
                    mkdir(historyThisRun)
                    for jOld=1:numel(priorOutputs)
                        old=priorOutputs{jOld};
                        coralLeaf(old);
                        mget(resultNet,old,historyThisRun);
                        coralCheckFile(resultNet,old,fullfile(historyThisRun,old));
                        delete(resultNet,old);
                    end
                catch
                    reportIssues{end+1}='Previous output cleanup was incomplete.';
                end
            end
            if makeLiPDIn.Value
                try
                    reportStatus('Results uploaded. Creating the LiPD file...')
                    makeLiPD(this_bib,this_cite,densityTotal,travelTotal,travelTotal_std,calcifTotal,calcifTotal_std,inputTopYear,this_year,this_month,coralDir,dirRow)
                catch
                    reportIssues{end+1}='LiPD export failed. Check the citation and LiPD utilities.';
                end
            end
            submitKey=coralName;
            if ~isempty(sectionName), submitKey=[coralName '_' sectionName]; end
            for logAttempt=1:2
                try
                    if logAttempt==1
                        reportStatus('Results uploaded. Updating the CoralCache log and leaderboard...')
                    else
                        reportStatus('Results uploaded. Retrying the CoralCache log update...')
                    end
                    coralLogSubmission(submitKey,outputDate,numel(densityTotal),confidenceBands.Value,contra,thick);
                    break
                catch
                    if logAttempt==2
                        reportIssues{end+1}='Log or leaderboard update unconfirmed. Check My profile before retrying.';
                    end
                end
            end
            catch growthFailure
                if growthID>0, try fclose(growthID); catch,end,end
                if ~submittingDone
                    userBands=priorBands; bandFrame=priorFrame; x_ang=priorAngle; x_ang_new=priorNewAngle;
                    processingGrowth=0;
                    if ~isempty(maskedSites), X(maskedSites)=maskedValues; end
                    if ~isempty(ha3) && isgraphics(ha3) && ~isequal(ha3,savedProgressAxes),delete(ha3);end
                    p1=savedProgress; ha3=savedProgressAxes; LDBdata=savedLDB;
                    totBands=savedCount;totBands2=savedIntervals;
                    try if isgraphics(dispVid), delete(dispVid); end, catch,end
                    clear closeStatus
                    set(lblLoading,'Visible','off');set(UserFig,'Color','k')
                    submitting=false; processPanel.Visible='on';
                    set([finishIn goBackIn],'Enable','on')
                    finishIn.String='Send outputs to CoralCache server';
                    warning('CoralCT:Submit','%s (%s)',submitStep,growthFailure.identifier)
                    uialert(UserFig,['Could not ' submitStep '. The local map is saved. Check the results before retrying, or choose Go back.'],'CoralCache')
                    return
                end
                reportIssues={'A follow-up action failed. Check the log and optional export.'};
            end
            reportStatus('Results uploaded. Returning to the home screen...')
            viewerControls=gobjects(0,1);
            p1=savedProgress;
            exitClickMode()
            if ~isempty(reportIssues)
                uialert(UserFig,strjoin([{'Map and CSV uploaded.'} reportIssues],' '),'CoralCache','Icon','warning')
            end

            if ~isempty(processPanel) && isgraphics(processPanel), delete(processPanel); end
            processPanel = [];
            set(UserFig,'Color',themeColor2)
            resetAxes
            clear closeStatus
            mainMenu
            moveOn = 1;

        end

        function exitClickMode
            if ~submitting && ~isempty(processPanel) && isgraphics(processPanel)
                delete(processPanel)
                processPanel = [];
            end
            delete(qcTools(isgraphics(qcTools)))
            delete(qcKey(isgraphics(qcKey)))
            qcTools = [];
            qcKey = [];
            if ~isempty(observerView)
                observerView.close()
                observerView = [];
            end

            set(acceptButMoreProposedIn,'Visible','off')
            set(acceptButManualProposedIn,'Visible','off')
            set(acceptAndDoneProposedIn,'Visible','off')
            set(rejectAndAutoProposedIn,'Visible','off')
            set(rejectAndManualProposedIn,'Visible','off')
            set(brightnessIn,'Visible','off')
            set(contrastIn,'Visible','off')
            set(thickSetIn,'Visible','off')
            set(locSetIn,'Visible','off')
            set(rotSetIn,'Visible','off')
            set(thickIn,'Visible','off')
            set(positionIn,'Visible','off')
            set(rotationIn,'Visible','off')
            set(htext1,'Visible','off')
            set(htext2,'Visible','off')
            set(htext3,'Visible','off')
            set(htext4,'Visible','off')
            set(htext5,'Visible','off')
            set(htext6,'Visible','off')
            set(htext7,'Visible','off')
            set(htext8,'Visible','off')
            set(htext8b,'Visible','off')
            set(htext9,'Visible','off')
            set(lblBright,'Visible','off')
            set(lblContrast,'Visible','off')
            set(lblThick,'Visible','off')
            set(lblPos,'Visible','off')
            set(lblRot,'Visible','off')
            set(jumpSetIn,'Visible','off')
            set(jumpIn,'Visible','off')
            set(deleteSetIn,'Visible','off')
            set(deleteIn,'Visible','off')
            set(defaultIn,'Visible','off')
            set(projIn,'Visible','off')
            set(doneIn,'Visible','off')
            set(clickIn,'Visible','off')
            set(dispAiIn,'Visible','off')
            set(doneBandIn,'Visible','off')
            set(redoBandIn,'Visible','off')
            set(drawDeleteBox1In,'Visible','off')
            set(drawDeleteBox2In,'Visible','off')
            %set(resetBandIn,'Visible','off')
            set(processIn,'Visible','off')
            set(dispSmoothBandsIn,'Visible','off')
            set(dispInterpClicksIn,'Visible','off')
            set(insertSetIn,'Visible','off')
            set(insertIn,'Visible','off')
            set(eraseSetIn,'Visible','off')
            set(eraseIn,'Visible','off')
            set(lblClick,'Visible','off')
            set(lblLoading,'Visible','off')
            set(autoDisableIn,'Visible','off')
            set(autoEnableIn,'Visible','off')
            set(lblAutoDetectionDisabled,'Visible','off')
            set(lblAutoDetectionEnabled,'Visible','off')
            set(lblAutoDetection,'Visible','off')
            set(saveScreenshotIn,'Visible','off')
            set(viewScreenshotsIn,'Visible','off')
            set(flipBandsIn,'Visible','off')
            set(twistBandsIn,'Visible','off')
            set(swapBandsIn,'Visible','off')
            set(shiftBandsIn,'Visible','off')

            set(viewNotesIn,'Visible','off')
            set(editNotesIn,'Visible','off')
            set(filterEditIn,'Visible','off')
            set(hideNotesIn,'Visible','off')
            set(htextNotes,'Visible','off')

            set(editBreaksIn,'Visible','off')
            set(doneBreaksIn,'Visible','off')
            set(breaksApplyIn,'Visible','off')
            set(breaksSetIn,'Visible','off')
            set(breaksIn,'Visible','off')
            set(breaksTextIn,'Visible','off')

            set(panIn,'Visible','off')
            set(panOut,'Visible','off')
            set(zoomInIn,'Visible','off')
            set(zoomInOut,'Visible','off')
            set(zoomOutIn,'Visible','off')

            delete(p1)

            delete(ha)

            if ct == 1
                delete(ha2)
                delete(p_axial)
                delete(p_arc)
                delete(p_box)
                delete(b_points)
                delete(p_degrees)
                delete(t_degrees)
            end

        end



        moveOn = 0;

        if comparing
            checkPos = [875 745 203 29];
            limitsPos = [875 713 203 29];
        else
            checkPos = [178 742 147 26];
            limitsPos = [10 15 150 30];
        end
        qcTools = gobjects(1,3);
        qcTools(1) = coralUi(@uicontrol,figscale,13,UserFig,'Style','pushbutton','String','Check bands', ...
            'Tag','CoralCheckBands','Position',figscale*[20 742 145 26],'Units','normalized', ...
            'Visible','off','FontSize',fsize1,'BackgroundColor',[.69 .91 .84],'Callback',@checkNow);
        qcTools(2) = coralUi(@uicontrol,figscale,13,UserFig,'Style','checkbox','String','Show support', ...
            'Tag','CoralSupport','Position',figscale*checkPos,'Units','normalized','Value',0, ...
            'FontSize',fsize1,'BackgroundColor','k','ForegroundColor','w','Callback',@toggleSupport, ...
            'TooltipString','Lateral distance to stored points of this band. White dots mark samples on this plane.');
        qcTools(3) = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton','String','Check settings', ...
            'Tag','CoralLimits','Position',figscale*limitsPos,'Units','normalized','FontSize',fsize1, ...
            'BackgroundColor',[.81 .89 .94],'Callback',@editLimits);
        qcKey = gobjects(1,4);
        keyColors = [.18 1 .55;1 .79 .12;1 .27 .30;1 1 1];
        for kk=1:4
            qcKey(kk) = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','Visible','off','Position', ...
                figscale*[10+83*(kk-1) 654 83 22],'Units','normalized','BackgroundColor','k', ...
                'FontSize',max(8,fsize1-1),'ForegroundColor',keyColors(kk,:), ...
                'TooltipString','Support is distance to a same-band sample, including adjacent-slice copies. It does not measure accuracy.');
        end
        defaultMode
        if comparing
            fetch = @(choice) fetchObserverMap(viewerListing,choice,geometry);
            observerView = newObserverViewer(UserFig,ha,viewerListing.labels,fetch,geometry,figscale,fsize1);
        end

        try
            if ct == 1
                if smoothedBandsDrawn == 0
                    drawAndLabelBands
                else
                    drawAndLabelSmoothedBands
                end
            elseif ct == 0
                if smoothedBandsDrawn == 0
                    drawAndLabelBandsXray
                else
                    drawAndLabelSmoothedBandsXray
                end
            end
        catch displayFailure
            set(lblLoading,'Visible','off')
            set(UserFig,'Color',themeColor2)
            exitClickMode
            resetAxes
            mainMenu
            moveOn = 1;
            errordlg(['Cannot display core (019). ' displayFailure.message],'Open scan','modal')
            return
        end

        % button for adjusting auto-band detection method
        calibrateProposedIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Band-detection settings'},'Visible','off',...
            'Position',figscale*[180,10,200,30],'Units','normalized','BackgroundColor',[255, 189, 68]/256,'ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@adjustBandDetect_fun);

        calibrateProposedOut = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Go back'},'Visible','off',...
            'Position',figscale*[180,10,200,30],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@cancelAdjustBandDetect_fun);

        aboutCalibrateIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'What is this?'},'Visible','off',...
            'Position',figscale*[700,250,100,30],'Units','normalized','BackgroundColor','none','ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@aboutCalibrate_fun);

        aboutCalibrateCancelIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','pushbutton',...
            'String',{'Go back'},'Visible','off',...
            'Position',figscale*[700,250,100,30],'Units','normalized','BackgroundColor',[0.78,0.94,0.54],'ForegroundColor',[0,0,0],'FontSize',fsize1-2+fsizeAdd,'FontName','Arial','Callback',@aboutCalibrateCancel_fun);

        htextAbout2 = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String',' ',...
            'Position',figscale*[650,300,300,300],'Units','normalized','FontSize',fsize1-4,'FontName','Arial','Visible','off');

        proposed_bands = [];
        ha4 = [];
        p_prop4 = [];
        corePlot4 = [];
        filtParam1In = [];
        filtParam2In = [];
        smoothParam1In = [];
        smoothParam2In = [];
        lblParam1 = [];
        lblParam2 = [];
        lblSmoothParam1 = [];
        lblSmoothParam2 = [];
        lblFilterType = [];
        searchDistIn = [];
        lblSearchDist = [];

        function cancelAdjustBandDetect_fun(src,event)

            acceptRejectBackOn
            set(calibrateProposedIn,'Visible','on')
            set(calibrateProposedOut,'Visible','off')
            set(filterIn,'Visible','off')
            set(filtParam1In,'Visible','off')
            set(filtParam2In,'Visible','off')
            set(lblParam1,'Visible','off')
            set(lblParam2,'Visible','off')
            set(lblFilterType,'Visible','off')
            set(searchDistIn,'Visible','off')
            set(lblSearchDist,'Visible','off')
            set(aboutCalibrateIn,'Visible','off')
            set(aboutCalibrateCancelIn,'Visible','off')
            set(htextAbout2,'Visible','off')
            set(hideInterpIn,'Visible','off')
            set(showInterpIn,'Visible','off')
            try delete(p_prop4)
            catch
            end
            try delete(corePlot4)
            catch
            end
            try delete(ha4)
            catch
            end
            try delete(p_prop)
            catch
            end
            p_prop = plot(ha,proposed_bands(:,1).*hpxS,proposed_bands(:,2).*pxS,'mo');
            if ct
                set(ha2,'Units','Pixels','Position',figscale*[675,100,400,400],'Units','normalized')
            end

        end

        function aboutCalibrateCancel_fun(src,event)

            set(calibrateProposedIn,'Visible','on')
            set(calibrateProposedOut,'Visible','on')
            set(filterIn,'Visible','on')
            set(filtParam1In,'Visible','on')
            set(filtParam2In,'Visible','on')
            set(lblParam1,'Visible','on')
            set(lblParam2,'Visible','on')
            set(lblFilterType,'Visible','on')
            set(searchDistIn,'Visible','on')
            set(lblSearchDist,'Visible','on')
            set(aboutCalibrateIn,'Visible','on')
            set(aboutCalibrateCancelIn,'Visible','off')
            set(htextAbout2,'Visible','off')


        end

        function aboutCalibrate_fun(src,event)

            set(calibrateProposedIn,'Visible','off')
            set(calibrateProposedOut,'Visible','off')
            set(filterIn,'Visible','off')
            set(filtParam1In,'Visible','off')
            set(filtParam2In,'Visible','off')
            set(lblParam1,'Visible','off')
            set(lblParam2,'Visible','off')
            set(lblFilterType,'Visible','off')
            set(searchDistIn,'Visible','off')
            set(lblSearchDist,'Visible','off')
            set(aboutCalibrateIn,'Visible','off')
            set(aboutCalibrateCancelIn,'Visible','on')

            about_text_label2 = sprintf(['Automatic band detection works by filtering the core image ' ...
                'and tracing both left and right the "valley" of low (or high) density of the ' ...
                'identified band. This process depends on how the image is filtered (blurred), ' ...
                'and there are many ways to do that. Here, you can choose two different ' ...
                'types of filters and adjust the parameters of the filter. The idea is to ' ...
                'adjust the setting until the proposed band (the magenta dots) fit well to the ' ...
                'band visible on the image. Note that this feature may not work well for all ' ...
                'cores and it should not be relied up blindly. Automatic detection is meant to ' ...
                'be a convenience to enable quicker analysis of nicely-banded corals, but corals ' ...
                'with complicated banding patterns or low-resolution scans will likely need to be clicked ' ...
                'on manually.']);

            set(htextAbout2,'String',about_text_label2)


            set(htextAbout2,'String',about_text_label2,'Visible','on','Units','pixels',...
                'Position',figscale*[650,300,400,300],'Units','normalized','HorizontalAlignment', 'left','BackgroundColor','none','ForegroundColor','w')

        end


        function adjustBandDetect_fun(src,event)

            acceptRejectOff
            set(calibrateProposedIn,'Visible','off')
            set(calibrateProposedOut,'Visible','on')
            set(aboutCalibrateIn,'Visible','on')
            set(hideInterpIn,'Visible','off')
            set(showInterpIn,'Visible','off')

            if ct == 1
                set(ha2,'Units','Pixels','Position',figscale*[875,40,200,200],'Units','normalized')
            end

            ha4 = uiaxes(UserFig,'Units','Pixels','Position',figscale*[50,50,600,600],'Units','normalized','Color','none','xcolor','k','ycolor','k');
            set(ha4,'XTick',[],'YTick',[]);
            ha4.InteractionOptions.DatatipsSupported = 'off';

            img_filt = imfilter(slabDraw,h1,'replicate');

            if ct
                corePlot4 = pcolor(ha4,[1:row].*hpxS,[1:layers].*pxS,img_filt);
                set(corePlot4,'EdgeColor','none')
                set(corePlot4,'EdgeColor','interp')
            else
                corePlot4 = imagesc(ha4,[1:row].*hpxS,[1:layers].*pxS,img_filt);
            end
            set(ha4,'PlotBoxAspectRatio',[1 1 1])
            set(ha4,'DataAspectRatio',[1 1 1])
            set(ha4,'Colormap',colormap('bone'))
            set(ha4,'CLim',contra);
            set(ha4,'YLim',currentYlim,'XLim',currentXlim)
            hold(ha4,'on')

            proposed_bands = bandDetection(x1,y1);
            p_prop4 = plot(ha4,proposed_bands(:,1).*hpxS,proposed_bands(:,2).*pxS,'mo');

            drawnow

            % initialize core menu
            filterIn = coralUi(@uicontrol,figscale,14,UserFig,'Style','popupmenu',...
                'Position',figscale*[700,550,150,30],'Units','normalized',...
                'String',{'Gaussian','Streak'},'Value',1,...
                'Callback',@chooseFilter,'Visible','on');

            filtParam1In = uicontrol(UserFig,'Style','slider',...
                'Position',figscale*[700,475,300,20],'Units','normalized',...
                'Min', 0.1,'Max', 30,'Value', filt_param1,'Callback', @filtParam1_Callback);

            filtParam2In = uicontrol(UserFig,'Style','slider',...
                'Position',figscale*[700,400,300,20],'Units','normalized',...
                'Min', 0.1,'Max', 18,'Value', filt_param2,'Callback', @filtParam2_Callback);

            searchDistIn = uicontrol(UserFig,'Style','slider',...
                'Position',figscale*[700,325,300,20],'Units','normalized',...
                'Min', 0.1,'Max', 3,'Value', 0.5,'Callback', @searchDist_Callback);

            lblParam1 = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String',sprintf('Filter width: %s mm',num2str(filtParam1In.Value)),'Position',figscale*[700,500,300,20],...
                'FontSize',fsize1-4,'FontName','Arial','Units','normalized','BackgroundColor','none','ForegroundColor','w');

            lblParam2 = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String',sprintf('Filter standard deviation: %s mm',num2str(filtParam2In.Value)),'Position',figscale*[700,425,300,20],...
                'FontSize',fsize1-4,'FontName','Arial','Units','normalized','BackgroundColor','none','ForegroundColor','w');

            lblSearchDist = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String',sprintf('Max vertical change per pixel: %s mm',num2str(searchDistIn.Value)),'Position',figscale*[700,350,300,20],...
                'FontSize',fsize1-4,'FontName','Arial','Units','normalized','BackgroundColor','none','ForegroundColor','w');

            lblFilterType = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String','Filter type','Position',figscale*[700,585,200,20],...
                'FontSize',fsize1-4,'FontName','Arial','Units','normalized','BackgroundColor','none','ForegroundColor','w');

        end

        function updateProposedBands
            try delete(p_prop4)
            catch
            end
            proposed_bands = bandDetection(x1,y1);
            p_prop4 = plot(ha4,proposed_bands(:,1).*hpxS,proposed_bands(:,2).*pxS,'mo');
        end

        function updateProposedBandsImage
            hold(ha4,'off')
            img_filt = imfilter(slabDraw,h1,'replicate');
            if ct
                corePlot4 = pcolor(ha4,[1:row].*hpxS,[1:layers].*pxS,img_filt);
                set(corePlot4,'EdgeColor','none')
                set(corePlot4,'EdgeColor','interp')
            else
                corePlot4 = imagesc(ha4,[1:row].*hpxS,[1:layers].*pxS,img_filt);
            end
            set(ha4,'PlotBoxAspectRatio',[1 1 1])
            set(ha4,'DataAspectRatio',[1 1 1])
            set(ha4,'Colormap',colormap('bone'))
            set(ha4,'CLim',contra);
            set(ha4,'YLim',currentYlim,'XLim',currentXlim)
            hold(ha4,'on')
        end

        function filtParam1_Callback(src,event)
            filt_param1 = filtParam1In.Value;
            updateFilter
            updateProposedBandsImage
            editingProposedSettings=1;
            updateProposedBands
            editingProposedSettings=0;
        end

        function filtParam2_Callback(src,event)
            filt_param2 = filtParam2In.Value;
            if filterIn.Value == 2
                filt_param2 = filt_param2*10;
            end
            updateFilter
            updateProposedBandsImage
            editingProposedSettings=1;
            updateProposedBands
            editingProposedSettings=0;
        end

        function searchDist_Callback(src,event)
            search_vertical_mm = searchDistIn.Value;
            editingProposedSettings=1;
            updateProposedBands
            editingProposedSettings=0;
            set(lblSearchDist,'String',sprintf('Max vertical change per pixel: %s mm',num2str(round(searchDistIn.Value*10)/10)))
        end

        filterIn = [];
        function chooseFilter(src,event)

            % filt_param1 = 11;
            % filt_param2 = 5;
            filtParam1In.Value = filt_param1;
            filtParam2In.Value = filt_param2;

            if filterIn.Value == 1
                filt_type = 'gaussian';
                h1 = fspecial('gaussian',max(1,round(filt_param1*((1./hpxS).*0.1))), ((1./hpxS).*0.1)*filt_param2);
                set(lblParam1,'String',sprintf('Filter width: %s mm',num2str(round(filtParam1In.Value*10)/10)))
                set(lblParam2,'String',sprintf('Filter standard deviation: %s mm',num2str(round(filtParam2In.Value*10)/10)))
            elseif  filterIn.Value == 2
                filt_type = 'streak';
                h1 = fspecial('motion',max(1,round(filt_param1*((1./hpxS).*0.1))),filt_param2);
                set(lblParam1,'String',sprintf('Streak length: %s mm',num2str(round(filtParam1In.Value*10)/10)))
                set(lblParam2,'String',sprintf(['Filter angle: %s' char(176)],num2str(round(filtParam2In.Value*10))))
            end

            updateFilter
            updateProposedBandsImage
            editingProposedSettings=1;
            updateProposedBands
            editingProposedSettings=0;

        end


        function updateFilter
            if strcmp(filt_type,'gaussian')
                h1 = fspecial('gaussian',max(1,round(filt_param1*((1./hpxS).*0.1))), ((1./hpxS).*0.1)*filt_param2);
                try
                    set(lblParam1,'String',sprintf('Filter width: %s mm',num2str(round(filtParam1In.Value*10)/10)))
                    set(lblParam2,'String',sprintf('Filter standard deviation: %s mm',num2str(round(filtParam2In.Value*10)/10)))
                catch
                end
            elseif  strcmp(filt_type,'streak')
                h1 = fspecial('motion',max(1,round(filt_param1*((1./hpxS).*0.1))),filt_param2);
                try
                    set(lblParam1,'String',sprintf('Streak length: %s mm',num2str(round(filtParam1In.Value*10)/10)))
                    set(lblParam2,'String',sprintf(['Filter angle: %s' char(176)],num2str(round(filtParam2In.Value*10))))
                catch
                end
            end
        end

        filt_param1 = 11;
        filt_param2 = 5;
        filt_type = 'gaussian';
        h1 = fspecial('gaussian',max(1,round(filt_param1*((1./hpxS).*0.1))), ((1./hpxS).*0.1)*filt_param2);
        search_vertical_mm = 0.5;
        editingProposedSettings=0;

        function proposed_points=bandDetection(x,y)

            if editingProposedSettings == 0
                %h1 = fspecial('gaussian',round(11*((1./hpxS).*0.1)), ((1./hpxS).*0.1)*5);
                updateFilter
            end

            img_filt = imfilter(double(slabDraw),h1,'replicate');

            img_min = min(min(img_filt));

            % max will be 60 degree angle
            max_ang = 60;
            mm_slope_tol = 3;
            h_pixels_slope = (mm_slope_tol/pxS)./(hpxS*tand(max_ang));

            search_offset = 0;

            search_vertical = round(search_vertical_mm/pxS); % number of pixels
            if search_vertical<1
                search_vertical = 1;
            end
            nDepth = size(img_filt,1);
            nLateral = size(img_filt,2);
            user_point = [min(nLateral,max(1,round(x/hpxS))),min(nDepth,max(1,round(y/pxS)))];
            proposed_points = user_point;
            if nDepth<3 || nLateral<2, return, end
            firstWindow = max(1,user_point(2)-search_vertical):min(nDepth,user_point(2)+search_vertical);
            [this_min,min_loc] = min(img_filt(firstWindow,user_point(1)));
            abs_min_loc = firstWindow(min_loc);

            valley_search_lims = 3.5; % mm
            valley_search_pxs = round(valley_search_lims/(pxS/10));

            valley_height_tolerance = 0.5;

            valley_lims = max(1,abs_min_loc-valley_search_pxs):min(nDepth,abs_min_loc+valley_search_pxs);
            if numel(valley_lims)>=3
                peak_locs = coralPeakLocations(img_filt(valley_lims,user_point(1)));
                lower_peaks = find(valley_lims(peak_locs)<abs_min_loc);
                upper_peaks = find(valley_lims(peak_locs)>abs_min_loc);
                search_midpoint = round(median(valley_lims));
                [a,lower_peak_loc] = min(abs(search_midpoint-(valley_lims(1)-1+peak_locs(lower_peaks))));
                peak = NaN(2,1);
                if length(img_filt(valley_lims(1)-1+peak_locs(lower_peaks(lower_peak_loc)),user_point(1)))==1
                    peak(1) = img_filt(valley_lims(1)-1+peak_locs(lower_peaks(lower_peak_loc)),user_point(1));
                end
                [a,upper_peak_loc] = min(abs(search_midpoint-(valley_lims(1)-1+peak_locs(upper_peaks))));
                if length(img_filt(valley_lims(1)-1+peak_locs(upper_peaks(upper_peak_loc)),user_point(1))) == 1
                    peak(2) = img_filt(valley_lims(1)-1+peak_locs(upper_peaks(upper_peak_loc)),user_point(1));
                end

                orig_valley_height = mean(peak,'omitnan')-this_min;

                conf_band = 1;
                band_coordinates = [user_point(1),abs_min_loc];
                counter = 1;
                this_x = user_point(1);
                latest_y = abs_min_loc;
                do_left = 1;
                slopeSign = 1;

                while conf_band==1
                    if do_left==1
                        this_x = this_x-1;
                    else
                        this_x = this_x+1;
                    end
                    if this_x<1
                        do_left = 0;
                        slopeSign = -1;
                        this_x = user_point(1);
                        latest_y = user_point(2);
                        search_offset = 0;
                        continue
                    elseif this_x>nLateral
                        break
                    end
                    current_search = max(1,latest_y-search_vertical+search_offset):...
                        min(nDepth,latest_y+search_vertical+search_offset);
                    if isempty(current_search), break, end

                    [this_min,min_loc] = min(img_filt(current_search,this_x));

                    abs_min_loc = current_search(min_loc);

                    valley_lims = max(1,abs_min_loc-valley_search_pxs):min(nDepth,abs_min_loc+valley_search_pxs);
                    if numel(valley_lims)<3, break, end
                    if numel(valley_lims)>=3
                        peak_locs = coralPeakLocations(img_filt(valley_lims,this_x));
                        lower_peaks = find(valley_lims(peak_locs)<abs_min_loc);
                        upper_peaks = find(valley_lims(peak_locs)>abs_min_loc);
                        search_midpoint = round(median(valley_lims));
                        peak = NaN(2,1);
                        [a,lower_peak_loc] = min(abs(search_midpoint-(valley_lims(1)-1+peak_locs(lower_peaks))));
                        if length(img_filt(valley_lims(1)-1+peak_locs(lower_peaks(lower_peak_loc)),this_x))
                            peak(1) = img_filt(valley_lims(1)-1+peak_locs(lower_peaks(lower_peak_loc)),this_x);
                        end
                        [a,upper_peak_loc] = min(abs(search_midpoint-(valley_lims(1)-1+peak_locs(upper_peaks))));
                        if length(img_filt(valley_lims(1)-1+peak_locs(upper_peaks(upper_peak_loc)),this_x))
                            peak(2) = img_filt(valley_lims(1)-1+peak_locs(upper_peaks(upper_peak_loc)),this_x);
                        end

                        this_valley_height = nanmean(peak)-this_min;

                        if this_valley_height>orig_valley_height*valley_height_tolerance && this_min > mean([contra(1),img_min]) %...
                            counter = counter+1;
                            latest_y = abs_min_loc;
                            band_coordinates(counter,:) = [this_x,abs_min_loc];

                            if counter>round(h_pixels_slope)
                                lengthfit = round(h_pixels_slope);
                            else
                                lengthfit = counter;
                            end
                            if counter > 2 && lengthfit>=2
                                if do_left == 1
                                    [x_check,idx] = sort(band_coordinates(:,1),'descend');
                                    y_check = band_coordinates(idx,2);
                                elseif do_left == 0
                                    [x_check,idx] = sort(band_coordinates(:,1),'ascend');
                                    y_check = band_coordinates(idx,2);
                                end
                                b = regress(y_check(1:lengthfit),[...
                                    ones(lengthfit,1),x_check(1:lengthfit)]);
                                if (b(2)*lengthfit)>mm_slope_tol*(lengthfit/h_pixels_slope)
                                    search_offset = -1*slopeSign;
                                elseif (b(2)*lengthfit)<-mm_slope_tol*(lengthfit/h_pixels_slope)
                                    search_offset = 1*slopeSign;
                                else
                                    search_offset = 0;
                                end
                            end

                        elseif do_left == 1
                            do_left = 0;
                            slopeSign = -1;
                            this_x = user_point(1);
                            latest_y = user_point(2);
                        elseif do_left == 0
                            conf_band = 0;
                        end

                    end
                end
            end
            trim_mm = 2;
            trim_pixels = round(trim_mm./hpxS);
            [b idx] = sort(band_coordinates(:,1));
            band_coordinates = band_coordinates(idx,:);
            if trim_pixels>0 && length(band_coordinates(:,1))>(trim_pixels*2.5)
                trim_inds = [1:trim_pixels,(length(band_coordinates(:,1))-trim_pixels):length(band_coordinates(:,1))];
                band_coordinates(trim_inds,:) = [];
            end
            if ct, band_coordinates(band_coordinates(:,2)>=layers,:) = []; end
            if isempty(band_coordinates)
                proposed_points = [user_point(1) max(1,min(layers-double(ct),user_point(2)))];
            else
                proposed_points = band_coordinates;
            end
        end

        coralViewerMenuReady(UserFig)
        while moveOn == 0 && isgraphics(UserFig)
            pause(0.1)
        end
    end

    function connection=connectScan(accountId)
        assert(isscalar(accountId) && ismember(accountId,1:3),'CoralCT:Storage','Unknown sample storage code.')
        for attempt=1:2
            try
                connection=sftp(ftp_ip2,ftp_user2,"Password",ftp_password);
                return
            catch
                if attempt==2
                    error('CoralCT:ScanConnection','Could not connect to the scan server. Please try again.')
                end
            end
        end
    end

    function findCoral(corName,secName,stageRoot)
        requireScanAccess(corName,secName);
        findCoralMetadata(corName,secName)
        [imageAccount,remoteScan]=coralScanRemote(coralDir,dirRow);
        mapConnection=connectScan(imageAccount);
        releaseConnection=onCleanup(@() close(mapConnection));
        cd(mapConnection,remoteScan)
        scanConnection=mapConnection;
        if ct
            fileOpen=fullfile(stageRoot,'dicoms');
            reused=false;
            if view_only
                showDownloadStage('Checking for a local copy of the scan...')
                localStarted=tic;
                reused=reuseViewDicoms(fullfile(selpath,'my_corals',corName,secName),...
                    fileOpen,scanConnection,1); % ZIP is directly inside the selected section
            end
            if reused
                currentZip=struct('source','Local','copy',toc(localStarted),'ready',true);
            else
                getScanArchive(scanConnection,stageRoot);
                extractScanArchive(fullfile(stageRoot,'dicoms.zip'),fileOpen)
            end
        else
            fileOpen=fullfile(stageRoot,'Xray');
            mkdir(fileOpen)
            mget(scanConnection,'xray.tiff',fileOpen);
        end
        infoHandle=fopen(fullfile(fileOpen,'CoreMetaData.csv'),'w');
        if infoHandle<0, error('CoralCT:ZipDestination','Cannot create scan metadata.'), end
        countBytes=fprintf(infoHandle,'%s\n%s\n',corName,secName);
        if fclose(infoHandle)~=0 || countBytes<=0
            error('CoralCT:ZipDestination','Cannot save scan metadata.')
        end
        [readCore,readSection]=coralLocalIdentity(stageRoot);
        if ~strcmp(readCore,corName) || ~strcmp(readSection,secName)
            error('CoralCT:InvalidSection','Cannot verify the downloaded section.')
        end
        if view_only, return, end
        mapName=coralScanMat(saveName,corName,secName);
        mapPath=fullfile(fileOpen,mapName);
        if isfile(mapPath)
            error('CoralCT:InvalidMap','The image archive unexpectedly contains this map. Check the archive before editing.')
        end
        % A missing map and an interrupted map transfer are distinct.
        try
            remoteFiles=dir(mapConnection);
            matches=remoteFiles(strcmp({remoteFiles.name},mapName));
        catch
            % A verified direct retrieval is possible even if listing fails.
            matches=struct('name',mapName,'bytes',NaN);
        end
        if isempty(matches), return, end
        try
            mget(mapConnection,mapName,fileOpen);
            localFile=dir(mapPath);
            if ~isscalar(matches) || ~isscalar(localFile) || localFile.bytes==0 || ...
                    (isfinite(matches.bytes) && localFile.bytes~=double(matches.bytes))
                error('CoralCT:InvalidMap','Incomplete map transfer.')
            end
            if ~any(strcmp(who('-file',mapPath),'userBands'))
                error('CoralCT:InvalidMap','Missing userBands.')
            end
        catch
            error('CoralCT:MapDownload','Could not verify your band map. The previous scan is unchanged. Retry when connected.')
        end
    end

    function [names,listing,conn]=sectionListing(scanId,partId)
        location=requireScanAccess(scanId,partId);
        [accountId,remote]=coralScanRemote(coralDir,location);
        conn=connectScan(accountId);
        try
            cd(conn,remote)
            allEntries=dir(conn);
            listing.index=location-1;
            listing.core=scanId;
            listing.section=partId;
            listing.server=accountId;
            listing.folder=remote;
            [listing.labels,listing.files]=observerCatalog(allEntries,scanId,partId);
            names=coralGrowthFiles(allEntries,listing.labels);
        catch listingError
            try close(conn), catch, end
            rethrow(listingError)
        end
    end

    function [names,listing]=findBandFiles(corName,secName)
        [names,listing,listingConnection]=sectionListing(corName,secName);
        close(listingConnection)
    end

    function getBandFile(corName,secName,bandName)
        if isempty(bandName), error('CoralCT:InvalidMap','Choose an output first.'), end
        transferGrowth(corName,secName,bandName)
    end

    function transferGrowth(scanId,partId,wanted)
        [names,~,growthConnection]=sectionListing(scanId,partId);
        closeGrowth=onCleanup(@() close(growthConnection));
        if ~isempty(wanted)
            if ~any(strcmp(names,wanted))
                error('CoralCT:InvalidMap','This growth file is no longer available. Select the scan again.')
            end
            names={wanted};
        end
        if isempty(names), return, end
        regionFolder=char(currentRegion);
        coralScanComponent(regionFolder,false)
        baseFolder=fullfile(selpath,'my_corals','datasets',regionFolder,scanId,partId);
        if ~isfolder(baseFolder), mkdir(baseFolder), end
        pending=newLoginStage(baseFolder);
        cleanupGrowth=onCleanup(@() removeLoginStage(pending));
        for whichFile=1:numel(names)
            name=['calcification_output_' names{whichFile} '.csv'];
            coralScanComponent(name,false)
            mget(growthConnection,name,pending);
            downloaded=dir(fullfile(pending,name));
            if ~isscalar(downloaded) || downloaded.bytes==0
                error('CoralCT:InvalidMap','The requested output was empty.')
            end
            movefile(fullfile(pending,name),fullfile(baseFolder,name),'f')
        end
    end

    function findCoralMetadata(corName,secName)

        thisSectionName = secName;
        thisCoralName = corName;

        dirRow=coralDirectoryRow(coralDir,thisCoralName,thisSectionName,true);
        flipCore=coralDir.data(dirRow-1,2);
        ct=coralDir.data(dirRow-1,12);
        gen = coralDir.textdata{dirRow,5};
        collectionYear = coralDir.data(dirRow-1,7);
        collectionMonth = coralDir.data(dirRow-1,6);
        dataOwner = coralDir.textdata{dirRow,6};
        dataOwners = strsplit(dataOwner,'//');
        currentRegion = coralDir.textdata{dirRow,3};
        HU2dens = [coralDir.data(dirRow-1,10), coralDir.data(dirRow-1,11)];
        xrayPos = coralDir.data(dirRow-1,13);
        xrayDPI = coralDir.data(dirRow-1,14);
    end

    function loadXray

        xrayinfo = imfinfo((fullfile(fileOpen,'xray.tiff')));

        if xrayinfo.SamplesPerPixel == 3
            slabDraw = double(rgb2gray(imread(fullfile(fileOpen,'xray.tiff'))));
        elseif xrayinfo.SamplesPerPixel == 1
            slabDraw = double(imread(fullfile(fileOpen,'xray.tiff')));
        end

        if range(slabDraw(:)) > 2^13 % 16 bit
            slabDraw = slabDraw/2^16;
        elseif range(slabDraw(:)) < 300 && range(slabDraw(:)) >2 % 8 bit
            slabDraw = slabDraw/256;
        end

        if xrayPos == 1
            slabDraw = int16((-slabDraw+1)*4000-1000);
        else
            slabDraw = int16(slabDraw*4000-1000);
        end

        if length(slabDraw(:,1)) > 1e4
            %slabDraw = imresize(slabDraw,0.5);
        end
        pxS = 25.4/xrayDPI;
        hpxS = 25.4/xrayDPI;
        [layers,col] = size(slabDraw);
        row = col;
    end

    function loadData
        titleName = 'loading CT data';
        regionalScale = strcmp(dataOwner,'TomDeCarlo') && ...
            (strcmp(currentRegion,'Eastern Australia') || strcmp(currentRegion,'New Caledonia'));
        [X,hpxS,pxS,geometryNotice] = coralReadCT(fileOpen,flipCore,regionalScale,@progressUpdate,@coralAskSpacing);
        if ~isempty(geometryNotice)
            geometryChoice = questdlg([geometryNotice newline 'Continue with this geometry?'], ...
                'Check DICOM geometry','Continue','Cancel','Cancel');
            if ~strcmp(geometryChoice,'Continue')
                X = [];
                error('CoralCT:Geometry','Canceled. Verify the scan geometry before proceeding.')
            end
        end
        [row,col,layers] = size(X);
    end

    function [maskedSites,maskedValues]=buildCore(coreKernel)
        if nargin==0, coreKernel=h2; end % standards retain the genus default

        % Script to build a map of where a core exists in a 3D coral CT scan

        %processNumber = processNumber + 1;
        titleName = 'Mapping Core';

        priorWarnings=warning;
        restoreCoreWarnings=onCleanup(@()warning(priorWarnings));
        warning('off','all')

        % scan the entire CT image
        bottomCore = 1;
        topCore = layers;

        % Apply the regional cutoff on one plane at a time. Never clone
        % the full volume or overwrite the raw HU used for density.
        regionalCutoff=coralMapRegional(dataOwner,currentRegion,HU2dens);

        % initialize matrix to store indices of where coral, cracks exist
        % The mask is binary. Crack differences take only -1, 0 and +1.
        coral = false(row,col,topCore);
        cracks = zeros(row,col,topCore,'int8');

        % keep track of size of coral in voxels and if an approximate cylinder
        ellA = zeros(length(bottomCore:topCore),1);
        corA = zeros(length(bottomCore:topCore),1);

        % store coordinates of extremes of outer edges of location of core
        center = zeros(topCore-bottomCore,2); % to store center of core in each layer
        leftMost = zeros(topCore-bottomCore,2);
        rightMost = zeros(topCore-bottomCore,2);
        topMost = zeros(topCore-bottomCore,2);
        bottomMost = zeros(topCore-bottomCore,2);

        % initialize crack variables and storage
        crackA = zeros(row,col);
        crackCheck = 0;
        crackExist = 0;
        crackLayers = zeros(1,layers);
        crackStart = 1;

        for i = bottomCore:topCore % loop through DICOM images

            [planeMask,thresh]=coralMapSlice(X(:,:,i),coreKernel,regionalCutoff);
            coral(:,:,i)=planeMask;

            if thresh > -800 && sum(sum(coral(:,:,i))) > 500

                % coordinates of core
                [r,c] = find(coral(:,:,i));

                [val,loc] = max(r);
                topMost(i,1:2) = [c(loc),r(loc)];
                [val,loc] = min(r);
                bottomMost(i,1:2) = [c(loc),r(loc)];
                [val,loc] = max(c);
                rightMost(i,1:2) = [c(loc),r(loc)];
                [val,loc] = min(c);
                leftMost(i,1:2) = [c(loc),r(loc)];

                % determine the upperright, upperleft, lowerright, lowerleft
                [val,loc1] = max(r.*c); % note that 'val' does not matter for our purposes
                [val,loc2] = max((row-r).*(col-c));
                [val,loc3] = max((row-r).*c);
                [val,loc4] = max(r.*(col-c));

                % define the center.
                center(i,:) = [round((rightMost(i,1)+leftMost(i,1))/2),round((topMost(i,2)+bottomMost(i,2))/2)];

                % check if an ellipse can be defined
                check = 0;
                try
                    [z, a, b, alpha] = fitellipse([leftMost(i,1:2);topMost(i,1:2);rightMost(i,1:2);bottomMost(i,1:2);...
                        c(loc1),r(loc1);c(loc2),r(loc2);c(loc3),r(loc3);c(loc4),r(loc4)]);
                    check = 1;
                catch
                end

                if check == 1

                    ellA(i) = pi*a*b; % calculate area of ellipse
                    corA(i) = sum(sum(coral(:,:,i))); % area of coral

                    if i > 1 && (ellA(i)-corA(i))/ellA(i)*100 > crackTol % is percent crack > tolerance% ?
                        if crackCheck == 0 % not previous in a crack
                            crackCheck = 2; % start potential crack
                            crackStart = i; % note which layer the crack started in
                            crackA = coral(:,:,crackStart-1)-coral(:,:,i); % define crack area
                            cracks(:,:,i) = coral(:,:,crackStart-1)-coral(:,:,i); % store crack
                        else % previousy in a crack
                            crackA = crackA+coral(:,:,crackStart-1)-coral(:,:,i); % add on to crack area
                            crackA(crackA>0) = 1; % reset crack area to binary
                            crackA(crackA<0) = 0;
                            cracks(:,:,i) = coral(:,:,crackStart-1)-coral(:,:,i); % store crack
                        end
                    elseif crackCheck > 0 % potentially exited a crack
                        crackCheck = crackCheck - 1; % allow one layer to miss tolerance before reseting
                        if crackCheck == 0 % exited a crack
                            crackA = zeros(row,col); % reset crack area
                            if crackExist == 0 % if it was not a crack
                                cracks(:,:,crackStart:i) = 0; % delete the potential crack
                            end
                            crackExist = 0; % reset if crack was exited
                        end
                    end

                    if sum(crackA(coral(:,:,crackStart)==1)) > 0.75*sum(sum(sum(coral(:,:,i))))
                        crackExist = 1; % crack found
                        crackLayers(crackStart-1:i+1) = 1; % note which layers are crack layers
                    end

                end

            end

            %progressUpdate((i-bottomCore+1)/((topCore-bottomCore)))
            progressUpdate(i/topCore)

        end

        maskedSites=[]; maskedValues=[];
        if nargout>0
            maskedSites=find(cracks==1); maskedValues=X(maskedSites);
            X(maskedSites)=NaN;
        else
            X(cracks==1)=NaN;
        end

    end

    function densityBetweenBands

        % function to compute density between annual density bands in coral CT scans

        %processNumber = processNumber + 1;
        titleName = 'Annual density';

        % initialize storage
        densityTotal = zeros(totBands2-1,1);

        % prog bar reset
        p1 = patch(ha3,[0 0 1 1],[0 1 1 0],[0.2 0.2 0.2]);

        % loop through denisty bands less one because can only compute density
        % between consecutive bands
        for i = 1:totBands2-1

            if ~any(i==breaksBands) % not a skipped band

                titleName = 'Calculating annual density';
                progressUpdate(i/(totBands2-1));

                % Gather the same voxels in MATLAB linear-index order, without
                % allocating or scanning a full CT volume for every interval.
                mDens = coralIntervalMean(X,coral,LDBdata(:,:,i),LDBdata(:,:,i+1));

                % assign mean density of this band
                densityTotal(i) = (nanmean(mDens)-HU2dens(2))/HU2dens(1); % mean density

            end

        end

    end

    function densityBetweenBandsXray

        % initialize storage
        densityTotal = zeros(totBands2-1,1);

        % loop through denisty bands less one because can only compute density
        % between consecutive bands
        for i = 1:totBands2-1

            if ~any(i==breaksBands) % not a skipped band

                densityLDBdata = layers-LDBdata;

                theseXs1 = find(~isnan(densityLDBdata(:,i)'));
                theseXs2 = find(~isnan(densityLDBdata(:,i+1)'));

                theseYs = [densityLDBdata(:,i)',fliplr(densityLDBdata(:,i+1)')];
                theseYs = theseYs(~isnan(theseYs));

                [colGrid ,layerGrid] = meshgrid(1:col,1:layers);

                [count4dens1,count4dens2] = inpolygon(colGrid(:),layerGrid(:),[theseXs1,fliplr(theseXs2)],theseYs);
                count4dens = count4dens1+count4dens2;
                count4dens(count4dens>0) = 1;

                count4dens = reshape(count4dens,size(slabDraw));

                theseDens = slabDraw(logical(count4dens));

                densityTotal(i) = mean(theseDens);

            end

        end

    end

    function volumeDensity

        % Script to compute volume and mean density of a coral CT scan. Requires
        % that 'buildCore' and 'coralStandardCurve' have already been executed.

        % check for where the core has not been built yet
        unBuilt = [1:bottomCore-1, topCore+1:layers];

        % add on to existing core where it is not already built
        for k = 1:length(unBuilt)
            i = unBuilt(k);
            filteredXcore(:,:) = imfilter(X(:,:,i), h2,'replicate');
            thresh = multithresh(filteredXcore,1);
            if thresh > -800
                coral(:,:,i) = filteredXcore>thresh;
            else
                altThresh = multithresh(filteredXcore,3);
                if altThresh(2) > -800
                    coral(:,:,i) = filteredXcore>altThresh(2);
                elseif altThresh(3) > -800
                    coral(:,:,i) = filteredXcore>altThresh(3);
                end
            end
        end

        % now calculate volume and density

        pxT = sum(sum(sum(coral))); % total voxels in core

        volume = pxT*((hpxS/10)*(hpxS/10)*(pxS/10)); % volume in cm^3

        % mean whole-core density
        densityWholeCore = (mean(X(coral==1))-HU2dens(2))/HU2dens(1);

    end


    function extension_rate

        % initialize some storage matrices here, see their usage below
        totBands = length(find(max(max(userBands)))>0);

        n_traces = 5e3;

        % make smoothed bands first
        [rowMesh ,colMesh] = meshgrid(1:row,1:col);
        LDBdata = zeros(row,col,totBands);
        band_filt = zeros(size(LDBdata));

        % prog bar reset
        p1 = patch(ha3,[0 0 1 1],[0 1 1 0],[0.2 0.2 0.2]);

        for i4 = 1:totBands

            titleName = 'Calculating annual extension';
            progressUpdate(i4/totBands);
            bandSamples = userBands(:,:,i4);
            if max(max(bandSamples))>0
                [r,c,v] = find(bandSamples);
                warning('off','all');
                surfaceGrid = round(griddata(r,c,double(v.'),rowMesh,colMesh));
                if length(surfaceGrid)>1
                    LDBdata(:,:,i4) = permute(surfaceGrid,[2,1,3]);
                end
                warning('on','all');
            end
            band_filt(:,:,i4) = nanconv(LDBdata(:,:,i4), h3, 'nanout','edge');
        end

        totBands2 = length(find(max(max(~isnan(band_filt))))>0);
        extension = NaN(totBands2-1,n_traces);

        % can use those later for plotting in 3d if desired
        pointsX = NaN(totBands2,n_traces);
        pointsY = NaN(totBands2,n_traces);

        % loop through all bands less one because can only measure rates between
        % consecutive bands
        for i = 1:totBands2-1

            if ~any(i==breaksBands) % not a skipped band
                % seed random points within this band
                n_points = 0;
                counter = 0;
                upperGrid = band_filt(:,:,i);
                max_top_band = max(max(upperGrid));
                [dx,dy] = gradient(band_filt(:,:,i+1)*pxS/hpxS);
                % dx and dy are dimensionless physical slopes (mm/mm).
                % Convert the lateral normal components to pixels per Z layer
                % once per band. Keep the original Z grid and distance in mm.
                if coralUnequalSpacing(hpxS,pxS)
                    pixelsPerLayer = pxS/hpxS;
                    dx = dx .* pixelsPerLayer;
                    dy = dy .* pixelsPerLayer;
                end
                v = ~isnan(band_filt(:,:,i+1)) & ~isnan(dx) & ~isnan(dy);
                [r,c] = find(v);
                rand_idx = randperm(length(r));
                sampled_x = c(rand_idx);
                sampled_y = r(rand_idx);
                while n_points<n_traces && counter<length(sampled_y)
                    counter = counter+1;
                    new_x = sampled_x(counter);
                    new_y = sampled_y(counter);
                    if ~isnan(band_filt(new_y,new_x,i+1))...
                            && coral(new_y,new_x,LDBdata(new_y,new_x,i+1)) == 1

                        this_path_z = band_filt(new_y,new_x,i+1):0.1:max_top_band;
                        z_relative = this_path_z-min(this_path_z);
                        this_path_x = new_x-z_relative.*dx(new_y,new_x);
                        this_path_y = new_y-z_relative.*dy(new_y,new_x);

                        to_remove = find(this_path_x<1 | this_path_x>col |...
                            this_path_y<1 | this_path_y>row);
                        this_path_x(to_remove) = [];
                        this_path_y(to_remove) = [];
                        this_path_z(to_remove) = [];

                        % Vectorize only the lookup. Keep the original colon
                        % samples, rounding, order, tie rule and distance formula.
                        pathIndex = round(this_path_y)+(round(this_path_x)-1)*row;
                        costFun = abs(this_path_z-reshape(upperGrid(pathIndex),1,[]));

                        [dif,layerTop]  = min(costFun);

                        if dif <=1 % successfully traced between bands

                            n_points = n_points+1;
                            pointsX(i,n_points) = new_x;
                            pointsY(i,n_points) = new_y;

                            extension(i,n_points) = sqrt(((this_path_x(layerTop)-new_x)*hpxS)^2 +...
                                ((this_path_y(layerTop)-new_y)*hpxS)^2 + ...
                                (pxS*(this_path_z(layerTop)-this_path_z(1)))^2);

                        end
                    end
                end
            end
        end

    end


    function extension_rate_Xray

        % initialize some storage matrices here, see their usage below
        totBands = length(find(max(userBands))>0);

        n_traces = 1e3;

        % make smoothed bands first
        LDBdata = zeros(col,totBands);
        band_filt = NaN(size(LDBdata));
        h2d = sum(h3);
        h2mid = ceil(length(h3(:,1))/2);
        for i4 = 1:totBands
            if max(max(userBands(:,i4)))>0
                c = find(userBands(:,i4));
                if numel(c)<2
                    continue
                end
                this_band_interp = interp1(c,userBands(c,i4),min(c):max(c));

                for i5 = min(c):max(c)
                    h2x = i5-h2mid:i5-h2mid+length(h2d)-1;
                    thisH2d = h2d;
                    thisH2d(h2x < min(c)) = [];
                    h2x(h2x < min(c)) = [];
                    thisH2d(h2x > max(c)) = [];
                    h2x(h2x > max(c)) = [];
                    h2x = h2x-min(c)+1;
                    thisH2d = thisH2d./sum(thisH2d);
                    band_filt(i5,i4) = sum(this_band_interp(h2x).*thisH2d);
                end
            end
        end
        LDBdata = band_filt;

        totBands2 = totBands;
        extension = NaN(totBands2-1,n_traces);

        % loop through all bands less one because can only measure rates between
        % consecutive bands
        for i = 1:totBands2-1

            if ~any(i==breaksBands) % not a skipped band
                c = find(userBands(:,i+1));
                extension(i,:) = coralXrayPaths(band_filt(:,i),band_filt(:,i+1),c,hpxS,pxS,n_traces);
                if all(isnan(extension(i,:)))
                    fprintf(2,'CoralCT X-ray interval %d has no supported traces. Extension is missing.\n',i)
                end
            end
        end
        missingIntervals = setdiff(find(all(isnan(extension),2)),breaksBands);
        if ~isempty(missingIntervals) && exist('UserFig','var') && isgraphics(UserFig)
            warndlg(sprintf(['No valid X-ray measurements for %d interval(s). ' ...
                'Extension and calcification will be missing for those intervals.'], ...
                numel(missingIntervals)),'Check X-ray overlap')
        end

    end


processingGrowth = 0;

    function progressUpdate(fraction)

        if (strcmp(CoralCTformat,'mchips') || strcmp(CoralCTformat,'windows')) && ct && processingGrowth == 1
            % Reuse one graphic per stage and skip redundant percentage updates.
            barState = getappdata(ha3,'CoralGrowthBar');
            percentDone = round(100*fraction);
            if ~isempty(barState) && isgraphics(barState.handle) && ...
                    isequal(barState.handle,p1) && strcmp(barState.name,titleName) ...
                    && barState.percent==percentDone && fraction<1
                return
            end
            if doingDensCalib == 1
                title(ha3,[titleName,': ',num2str(round(fraction*100)),'%'],'Color','k')
            else
                title(ha3,[titleName,': ',num2str(round(fraction*100)),'%'],'Color','white')
            end
            set(ha3,'Color',[0.2 0.2 0.2])
            if isempty(barState) || ~isgraphics(barState.handle) || ...
                    ~isequal(barState.handle,p1) || ~strcmp(barState.name,titleName)
                p1 = patch(ha3,[0 0 fraction fraction],[0 1 1 0],themeColor1);
            else
                set(p1,'XData',[0 0 fraction fraction])
            end
            setappdata(ha3,'CoralGrowthBar',struct('handle',p1,'name',titleName,'percent',percentDone))
            if fraction>=1, drawnow, else, drawnow limitrate, end
            return
        else
            title(ha3,[titleName,': ',num2str(round(fraction*100)),'%'],'Color','k')
            set(ha3,'Color',[1,1,1])
        end

        if mod(1,2)==0
            patch(ha3,[0 0 fraction fraction],[0 1 1 0],themeColor1)
        else
            p1 = patch(ha3,[0 0 fraction fraction],[0 1 1 0],themeColor1);
        end
        drawnow

    end

    h3_defined = 0;
    function chooseCoreFilter

        % filter for core identification
        % first number is size (in voxels), second number is standard deviation
        % (in voxels). Enter 'hpxS' in workspace after loading a core to
        % see the length of one voxel (in mm). Enter 'surf(h2)' in workspace to
        % visualize what the filter looks like.
        conversion_factor = (1./hpxS).*0.1; %(pixels per 0.1mm)
        if h3_defined == 0
            h3_width = 40;
            h3_std = 15;
            h3_defined = 1;
        end
        h3 = fspecial('gaussian',round(h3_width*conversion_factor), h3_std*conversion_factor);
        % Viewer centering and calibration continue to use the preset.
        h2=coralMapKernel(gen,hpxS,[]);

    end



    function [z, a, b, alpha] = fitellipse(x, varargin)
        %FITELLIPSE   least squares fit of ellipse to 2D data
        %
        %   [Z, A, B, ALPHA] = FITELLIPSE(X)
        %       Fit an ellipse to the 2D points in the 2xN array X. The ellipse is
        %       returned in parametric form such that the equation of the ellipse
        %       parameterised by 0 <= theta < 2*pi is:
        %           X = Z + Q(ALPHA) * [A * cos(theta); B * sin(theta)]
        %       where Q(ALPHA) is the rotation matrix
        %           Q(ALPHA) = [cos(ALPHA), -sin(ALPHA);
        %                       sin(ALPHA), cos(ALPHA)]
        %
        %       Fitting is performed by nonlinear least squares, optimising the
        %       squared sum of orthogonal distances from the points to the fitted
        %       ellipse. The initial guess is calculated by a linear least squares
        %       routine, by default using the Bookstein constraint (see below)
        %
        %   [...]            = FITELLIPSE(X, 'linear')
        %       Fit an ellipse using linear least squares. The conic to be fitted
        %       is of the form
        %           x'Ax + b'x + c = 0
        %       and the algebraic error is minimised by least squares with the
        %       Bookstein constraint (lambda_1^2 + lambda_2^2 = 1, where
        %       lambda_i are the eigenvalues of A)
        %
        %   [...]            = FITELLIPSE(..., 'Property', 'value', ...)
        %       Specify property/value pairs to change problem parameters
        %          Property                  Values
        %          =================================
        %          'constraint'              {|'bookstein'|, 'trace'}
        %                                    For the linear fit, the following
        %                                    quadratic form is considered
        %                                    x'Ax + b'x + c = 0. Different
        %                                    constraints on the parameters yield
        %                                    different fits. Both 'bookstein' and
        %                                    'trace' are Euclidean-invariant
        %                                    constraints on the eigenvalues of A,
        %                                    meaning the fit will be invariant
        %                                    under Euclidean transformations
        %                                    'bookstein': lambda1^2 + lambda2^2 = 1
        %                                    'trace'    : lambda1 + lambda2     = 1
        %
        %           Nonlinear Fit Property   Values
        %           ===============================
        %           'maxits'                 positive integer, default 200
        %                                    Maximum number of iterations for the
        %                                    Gauss Newton step
        %
        %           'tol'                    positive real, default 1e-5
        %                                    Relative step size tolerance
        %   Example:
        %       % A set of points
        %       x = [1 2 5 7 9 6 3 8;
        %            7 6 8 7 5 7 2 4];
        %
        %       % Fit an ellipse using the Bookstein constraint
        %       [zb, ab, bb, alphab] = fitellipse(x, 'linear');
        %
        %       % Find the least squares geometric estimate
        %       [zg, ag, bg, alphag] = fitellipse(x);
        %
        %       % Plot the results
        %       plot(x(1,:), x(2,:), 'ro')
        %       hold on
        %       % plotellipse(zb, ab, bb, alphab, 'b--')
        %       % plotellipse(zg, ag, bg, alphag, 'k')
        %
        %   See also PLOTELLIPSE

        % Copyright Richard Brown, this code can be freely used and modified so
        % long as this line is retained
        error(nargchk(1, 5, nargin, 'struct'))

        % Default parameters
        params.fNonlinear = true;
        params.constraint = 'bookstein';
        params.maxits     = 200;
        params.tol        = 1e-5;

        % Parse inputs
        [x, params] = parseinputs(x, params, varargin{:});

        % Constraints are Euclidean-invariant, so improve conditioning by removing
        % centroid
        centroid = mean(x, 2);
        x        = x - repmat(centroid, 1, size(x, 2));

        % Obtain a linear estimate
        switch params.constraint
            % Bookstein constraint : lambda_1^2 + lambda_2^2 = 1
            case 'bookstein'
                [z, a, b, alpha] = fitbookstein(x);

                % 'trace' constraint, lambda1 + lambda2 = trace(A) = 1
            case 'trace'
                [z, a, b, alpha] = fitggk(x);
        end % switch

        % Minimise geometric error using nonlinear least squares if required
        if params.fNonlinear
            % Initial conditions
            z0     = z;
            a0     = a;
            b0     = b;
            alpha0 = alpha;

            % Apply the fit
            [z, a, b, alpha, fConverged] = ...
                fitnonlinear(x, z0, a0, b0, alpha0, params);

            % Return linear estimate if GN doesn't converge
            if ~fConverged
                warning('fitellipse:FailureToConverge', ...'
                    'Gauss-Newton did not converge, returning linear estimate');
                z = z0;
                a = a0;
                b = b0;
                alpha = alpha0;
            end
        end

        % Add the centroid back on
        z = z + centroid;

    end % fitellipse



    function [z, a, b, alpha] = fitbookstein(x)
        %FITBOOKSTEIN   Linear ellipse fit using bookstein constraint
        %   lambda_1^2 + lambda_2^2 = 1, where lambda_i are the eigenvalues of A

        % Convenience variables
        m  = size(x, 2);
        x1 = x(1, :)';
        x2 = x(2, :)';

        % Define the coefficient matrix B, such that we solve the system
        % B *[v; w] = 0, with the constraint norm(w) == 1
        B = [x1, x2, ones(m, 1), x1.^2, sqrt(2) * x1 .* x2, x2.^2];

        % To enforce the constraint, we need to take the QR decomposition
        [Q, R] = qr(B);

        % Decompose R into blocks
        R11 = R(1:3, 1:3);
        R12 = R(1:3, 4:6);
        R22 = R(4:6, 4:6);

        % Solve R22 * w = 0 subject to norm(w) == 1
        [U, S, V] = svd(R22);
        w = V(:, 3);

        % Solve for the remaining variables
        v = -R11 \ R12 * w;

        % Fill in the quadratic form
        A        = zeros(2);
        A(1)     = w(1);
        A([2 3]) = 1 / sqrt(2) * w(2);
        A(4)     = w(3);
        bv       = v(1:2);
        c        = v(3);

        % Find the parameters
        [z, a, b, alpha] = conic2parametric(A, bv, c);

    end % fitellipse



    function [z, a, b, alpha] = fitggk(x)
        % Linear least squares with the Euclidean-invariant constraint Trace(A) = 1

        % Convenience variables
        m  = size(x, 2);
        x1 = x(1, :)';
        x2 = x(2, :)';

        % Coefficient matrix
        B = [2 * x1 .* x2, x2.^2 - x1.^2, x1, x2, ones(m, 1)];

        v = B \ -x1.^2;

        % For clarity, fill in the quadratic form variables
        A        = zeros(2);
        A(1,1)   = 1 - v(2);
        A([2 3]) = v(1);
        A(2,2)   = v(2);
        bv       = v(3:4);
        c        = v(5);

        % find parameters
        [z, a, b, alpha] = conic2parametric(A, bv, c);

    end



    function [z, a, b, alpha, fConverged] = fitnonlinear(x, z0, a0, b0, alpha0, params)
        % Gauss-Newton least squares ellipse fit minimising geometric distance

        % Get initial rotation matrix
        Q0 = [cos(alpha0), -sin(alpha0); sin(alpha0) cos(alpha0)];
        m = size(x, 2);

        % Get initial phase estimates
        phi0 = angle( [1 i] * Q0' * (x - repmat(z0, 1, m)) )';
        u = [phi0; alpha0; a0; b0; z0];

        % Iterate using Gauss Newton
        fConverged = false;
        for nIts = 1:params.maxits
            % Find the function and Jacobian
            [f, J] = sys(u);

            % Solve for the step and update u
            h = -J \ f;
            u = u + h;

            % Check for convergence
            delta = norm(h, inf) / norm(u, inf);
            if delta < params.tol
                fConverged = true;
                break
            end
        end

        alpha = u(end-4);
        a     = u(end-3);
        b     = u(end-2);
        z     = u(end-1:end);


        function [f, J] = sys(u)
            % SYS : Define the system of nonlinear equations and Jacobian. Nested
            % function accesses X (but changeth it not)
            % from the FITELLIPSE workspace

            % Tolerance for whether it is a circle
            circTol = 1e-5;

            % Unpack parameters from u
            phi   = u(1:end-5);
            alpha = u(end-4);
            a     = u(end-3);
            b     = u(end-2);
            z     = u(end-1:end);

            % If it is a circle, the Jacobian will be singular, and the
            % Gauss-Newton step won't work.
            %TODO: This can be fixed by switching to a Levenberg-Marquardt
            %solver
            if abs(a - b) / (a + b) < circTol
                warning('fitellipse:CircleFound', ...
                    'Ellipse is near-circular - nonlinear fit may not succeed')
            end

            % Convenience trig variables
            c = cos(phi);
            s = sin(phi);
            ca = cos(alpha);
            sa = sin(alpha);

            % Rotation matrices
            Q    = [ca, -sa; sa, ca];
            Qdot = [-sa, -ca; ca, -sa];

            % Preallocate function and Jacobian variables
            f = zeros(2 * m, 1);
            J = zeros(2 * m, m + 5);
            for i = 1:m
                rows = (2*i-1):(2*i);
                % Equation system - vector difference between point on ellipse
                % and data point
                f((2*i-1):(2*i)) = x(:, i) - z - Q * [a * cos(phi(i)); b * sin(phi(i))];

                % Jacobian
                J(rows, i) = -Q * [-a * s(i); b * c(i)];
                J(rows, (end-4:end)) = ...
                    [-Qdot*[a*c(i); b*s(i)], -Q*[c(i); 0], -Q*[0; s(i)], [-1 0; 0 -1]];
            end
        end
    end % fitnonlinear



    function [z, a, b, alpha] = conic2parametric(A, bv, c)
        % Diagonalise A - find Q, D such at A = Q' * D * Q
        [Q, D] = eig(A);
        Q = Q';

        % If the determinant < 0, it's not an ellipse
        if prod(diag(D)) <= 0
            error('fitellipse:NotEllipse', 'Linear fit did not produce an ellipse');
        end

        % We have b_h' = 2 * t' * A + b'
        t = -0.5 * (A \ bv);

        c_h = t' * A * t + bv' * t + c;

        z = t;
        a = sqrt(-c_h / D(1,1));
        b = sqrt(-c_h / D(2,2));
        alpha = atan2(Q(1,2), Q(1,1));
    end % conic2parametric



    function [x, params] = parseinputs(x, params, varargin)
        % PARSEINPUTS put x in the correct form, and parse user parameters

        % CHECK x
        % Make sure x is 2xN where N > 3
        if size(x, 2) == 2
            x = x';
        end
        if size(x, 1) ~= 2
            error('fitellipse:InvalidDimension', ...
                'Input matrix must be two dimensional')
        end
        if size(x, 2) < 6
            error('fitellipse:InsufficientPoints', ...
                'At least 6 points required to compute fit')
        end


        % Determine whether we are solving for geometric (nonlinear) or algebraic
        % (linear) distance
        if ~isempty(varargin) && strncmpi(varargin{1}, 'linear', length(varargin{1}))
            params.fNonlinear = false;
            varargin(1)       = [];
        else
            params.fNonlinear = true;
        end

        % Parse property/value pairs
        if rem(length(varargin), 2) ~= 0
            error('fitellipse:InvalidInputArguments', ...
                'Additional arguments must take the form of Property/Value pairs')
        end

        % Cell array of valid property names
        properties = {'constraint', 'maxits', 'tol'};

        while length(varargin) ~= 0
            % Pop pair off varargin
            property      = varargin{1};
            value         = varargin{2};
            varargin(1:2) = [];

            % If the property has been supplied in a shortened form, lengthen it
            iProperty = find(strncmpi(property, properties, length(property)));
            if isempty(iProperty)
                error('fitellipse:UnknownProperty', 'Unknown Property');
            elseif length(iProperty) > 1
                error('fitellipse:AmbiguousProperty', ...
                    'Supplied shortened property name is ambiguous');
            end

            % Expand property to its full name
            property = properties{iProperty};

            % Check for irrelevant property
            if ~params.fNonlinear && ismember(property, {'maxits', 'tol'})
                warning('fitellipse:IrrelevantProperty', ...
                    'Supplied property has no effect on linear estimate, ignoring');
                continue
            end

            % Check supplied property value
            switch property
                case 'maxits'
                    if ~isnumeric(value) || value <= 0
                        error('fitcircle:InvalidMaxits', ...
                            'maxits must be an integer greater than 0')
                    end
                    params.maxits = value;
                case 'tol'
                    if ~isnumeric(value) || value <= 0
                        error('fitcircle:InvalidTol', ...
                            'tol must be a positive real number')
                    end
                    params.tol = value;
                case 'constraint'
                    switch lower(value)
                        case 'bookstein'
                            params.constraint = 'bookstein';
                        case 'trace'
                            params.constraint = 'trace';
                        otherwise
                            error('fitellipse:InvalidConstraint', ...
                                'Invalid constraint specified')
                    end
            end % switch property
        end % while

    end % parseinputs

    function c = nanconv(a, k, varargin)
        % NANCONV Convolution in 1D or 2D ignoring NaNs.
        %   C = NANCONV(A, K) convolves A and K, correcting for any NaN values
        %   in the input vector A. The result is the same size as A (as though you
        %   called 'conv' or 'conv2' with the 'same' shape).
        %
        %   C = NANCONV(A, K, 'param1', 'param2', ...) specifies one or more of the following:
        %     'edge'     - Apply edge correction to the output.
        %     'noedge'   - Do not apply edge correction to the output (default).
        %     'nanout'   - The result C should have NaNs in the same places as A.
        %     'nonanout' - The result C should have ignored NaNs removed (default).
        %                  Even with this option, C will have NaN values where the
        %                  number of consecutive NaNs is too large to ignore.
        %     '2d'       - Treat the input vectors as 2D matrices (default).
        %     '1d'       - Treat the input vectors as 1D vectors.
        %                  This option only matters if 'a' or 'k' is a row vector,
        %                  and the other is a column vector. Otherwise, this
        %                  option has no effect.
        %
        %   NANCONV works by running 'conv2' either two or three times. The first
        %   time is run on the original input signals A and K, except all the
        %   NaN values in A are replaced with zeros. The 'same' input argument is
        %   used so the output is the same size as A. The second convolution is
        %   done between a matrix the same size as A, except with zeros wherever
        %   there is a NaN value in A, and ones everywhere else. The output from
        %   the first convolution is normalized by the output from the second
        %   convolution. This corrects for missing (NaN) values in A, but it has
        %   the side effect of correcting for edge effects due to the assumption of
        %   zero padding during convolution. When the optional 'noedge' parameter
        %   is included, the convolution is run a third time, this time on a matrix
        %   of all ones the same size as A. The output from this third convolution
        %   is used to restore the edge effects. The 'noedge' parameter is enabled
        %   by default so that the output from 'nanconv' is identical to the output
        %   from 'conv2' when the input argument A has no NaN values.
        %
        % See also conv, conv2
        %
        % AUTHOR: Benjamin Kraus (bkraus@bu.edu, ben@benkraus.com)
        % Copyright (c) 2013, Benjamin Kraus
        % $Id: nanconv.m 4861 2013-05-27 03:16:22Z bkraus $

        % Process input arguments
        for arg = 1:nargin-2
            switch lower(varargin{arg})
                case 'edge'; edge = true; % Apply edge correction
                case 'noedge'; edge = false; % Do not apply edge correction
                case {'same','full','valid'}; shape = varargin{arg}; % Specify shape
                case 'nanout'; nanout = true; % Include original NaNs in the output.
                case 'nonanout'; nanout = false; % Do not include NaNs in the output.
                case {'2d','is2d'}; is1D = false; % Treat the input as 2D
                case {'1d','is1d'}; is1D = true; % Treat the input as 1D
            end
        end

        % Apply default options when necessary.
        if(exist('edge','var')~=1); edge = false; end
        if(exist('nanout','var')~=1); nanout = false; end
        if(exist('is1D','var')~=1); is1D = false; end
        if(exist('shape','var')~=1); shape = 'same';
        elseif(~strcmp(shape,'same'))
            error([mfilename ':NotImplemented'],'Shape ''%s'' not implemented',shape);
        end

        % Get the size of 'a' for use later.
        sza = size(a);

        % If 1D, then convert them both to columns.
        % This modification only matters if 'a' or 'k' is a row vector, and the
        % other is a column vector. Otherwise, this argument has no effect.
        if(is1D);
            if(~isvector(a) || ~isvector(k))
                error('MATLAB:conv:AorBNotVector','A and B must be vectors.');
            end
            a = a(:); k = k(:);
        end

        % Flat function for comparison.
        o = ones(size(a));

        % Flat function with NaNs for comparison.
        on = ones(size(a));

        % Find all the NaNs in the input.
        n = isnan(a);

        % Replace NaNs with zero, both in 'a' and 'on'.
        a(n) = 0;
        on(n) = 0;

        % Check that the filter does not have NaNs.
        if(any(isnan(k)));
            error([mfilename ':NaNinFilter'],'Filter (k) contains NaN values.');
        end

        % Calculate what a 'flat' function looks like after convolution.
        if(any(n(:)) || edge)
            flat = conv2(on,k,shape);
        else flat = o;
        end

        % The line above will automatically include a correction for edge effects,
        % so remove that correction if the user does not want it.
        if(any(n(:)) && ~edge); flat = flat./conv2(o,k,shape); end

        % Do the actual convolution
        c = conv2(a,k,shape)./flat;

        % If requested, replace output values with NaNs corresponding to input.
        if(nanout); c(n) = NaN; end

        % If 1D, convert back to the original shape.
        if(is1D && sza(1) == 1); c = c.'; end

    end

    function coralLogSubmission(key,stamp,nBands,score,contrastPair,thickness)
        logConn=sftp(ftp_ip1,ftp_user1,"Password",ftp_password);
        endLog=onCleanup(@()coralCloseRemote(logConn));
        cd(logConn,'coralct/CoralCache')
        scratchLog=newLoginStage(tempdir);
        releaseLog=onCleanup(@()removeLoginStage(scratchLog));
        updated=fullfile(scratchLog,'new'); mkdir(updated)
        logName='log.csv'; leaderName='leaderboard_names.xlsx';
        mget(logConn,logName,scratchLog);
        srcLog=fullfile(scratchLog,logName);
        rows=coralReadTable(srcLog,8);
        [newRow,addCore,delta,seen]=coralLogDelta(rows,saveFileName,key,stamp,nBands,score,contrastPair,thickness);
        if seen,return,end
        uploadNames={}; originals={}; nets={};
        if addCore || delta>0
            mget(logConn,leaderName,scratchLog);
            srcBook=fullfile(scratchLog,leaderName);
            [~,~,book]=xlsread(srcBook);
            id=find(strcmp(book(:,1),saveFileName));
            if isempty(id)
            cols=coralDemoRoster(logConn,scratchLog);
                whichUser=find(strcmp(cols{1},saveFileName));
                assert(isscalar(whichUser),'CoralCT:Account','Ambiguous leaderboard account.')
                book(end+1,1:6)={saveFileName,cols{4}{whichUser},cols{5}{whichUser},double(addCore),delta,delta};
            else
                assert(isscalar(id),'CoralCT:Account','Duplicate leaderboard account.')
                book{id,4}=book{id,4}+addCore;
                book{id,5}=book{id,5}+delta;
                book{id,6}=book{id,6}+delta;
            end
            fileBook=fullfile(updated,leaderName);
            writecell(book,fileBook);
            uploadNames={fileBook}; originals={srcBook}; nets={logConn};
        end
        fileLog=fullfile(updated,logName);
        copyfile(srcLog,fileLog);
        bytes=coralFileBytes(srcLog);
        logID=fopen(fileLog,'a');
        assert(logID>=0)
        if ~isempty(bytes) && ~ismember(bytes(end),[10 13]),fprintf(logID,'\n');end
        writeCount=fprintf(logID,'%s\n',strjoin(newRow,','));
        assert(fclose(logID)==0 && writeCount>0)
        coralPublish([{logConn} nets],[{fileLog} uploadNames],false,[{srcLog} originals]);
    end
    function makeLiPD(this_bib,this_cite,densityTotal,travelTotal,travelTotal_std,calcifTotal,calcifTotal_std,inputTopYear,this_year,this_month,exportCatalog,exportRow)

        % save in LiPD format
        assert(length(this_bib)>3 && coralOwner(exportCatalog,exportRow,saveFileName,admin),'CoralCT:LiPD','Missing citation or export permission.')
        exportCore=exportCatalog.textdata{exportRow,1};
        exportPart=exportCatalog.textdata{exportRow,2};
        exportRegion=exportCatalog.textdata{exportRow,3};
        if length(this_bib)>3
            if coralOwner(exportCatalog,exportRow,saveFileName,admin) % only allow LiPD for core owner(s)
                %if makeLiPDIn.Value == 1 || makeLiPDIn2.Value == 1 % if set to create LiPD
                    try
                        bibtexEntry = this_bib;

                        % Regular expression to capture key-value pairs
                        % This pattern looks for 'key = {value}' or 'key = value' structures
                        pattern = '\s*(?<key>\w+)\s*=\s*\{?(?<value>[^}]+)\}?';

                        % Use regexp to find all matches and return them as a structure array
                        matches = regexp(bibtexEntry, pattern, 'names');

                        pattern2 = '\s*pages\s*=\s*\{?(?<value>[^}]+)\}?';
                        matches2 = regexp(bibtexEntry, pattern2, 'names');

                        temptab = struct2table(matches);
                        if length(matches2) && length(find(strcmp(temptab{:,1},'pages')))==0
                            matches(length(matches)+1).key = 'pages';
                            matches(length(matches)).value = matches2.value;
                        end

                        bibtab = struct2table(matches);

                        % initialize
                        citation_doi = {'no doi found'};
                        citation_title = {'no title found'};
                        citation_author = {'no author found'};
                        citation_journal = {'no journal found'};
                        citation_volume = {'no volume found'};
                        citation_number = {'no number found'};
                        citation_pages = {'no pages found'};
                        citation_year = {'no year found'};

                        doi_idx = find(strcmpi(bibtab{:,1},'DOI'));
                        if length(doi_idx)
                            citation_doi = bibtab{doi_idx(1),2};
                        end
                        title_idx = find(strcmpi(bibtab{:,1},'title'));
                        if length(title_idx)
                            citation_title = bibtab{title_idx,2};
                        end
                        author_idx = find(strcmpi(bibtab{:,1},'author'));
                        if length(author_idx)
                            citation_author = bibtab{author_idx,2};
                        end
                        journal_idx = find(strcmpi(bibtab{:,1},'journal'));
                        if length(journal_idx)
                            citation_journal = bibtab{journal_idx,2};
                        end
                        volume_idx = find(strcmpi(bibtab{:,1},'volume'));
                        if length(volume_idx)
                            citation_volume = bibtab{volume_idx,2};
                        end
                        number_idx = find(strcmpi(bibtab{:,1},'number'));
                        if length(number_idx)
                            citation_number = bibtab{number_idx,2};
                        end
                        page_idx = find(strcmpi(bibtab{:,1},'pages'));
                        if length(page_idx)
                            citation_pages = bibtab{page_idx,2};
                        end
                        year_idx = find(strcmpi(bibtab{:,1},'year'));
                        if length(year_idx)
                            citation_year = bibtab{year_idx,2};
                        end

                        lipd = struct;
                        measurementTable = struct;
                        year = struct;
                        year.description = 'calendar year CE';
                        year.primaryAgeColumn = 1;
                        year.proxy = [];
                        year.QCnotes = [];
                        year.samplingResolution = 'annual';
                        year.genus = exportCatalog.textdata{exportRow,5};
                        year.units = 'year CE';
                        year.variableName = 'year';
                        year.uncertainty = [];
                        year.uncertaintyUnits = '';
                        year.number = 1;
                        year.values = inputTopYear+1 - (length(densityTotal)-(length(densityTotal):-1:1)+1)';
                        year.missingValue = 'NaN';
                        year.hasMaxValue = nanmax(year.values);
                        year.hasMinValue = nanmin(year.values);
                        year.hasMeanValue = nanmean(year.values);
                        year.hasMedianValue = nanmedian(year.values);
                        year.TSid = strcat(exportCore,'.year');
                        measurementTable.year = year;
                        coralExtensionRate = struct;
                        coralExtensionRate.description = 'annual extension rate';
                        coralExtensionRate.primaryAgeColumn = 0;
                        coralExtensionRate.proxy = [];
                        coralExtensionRate.QCnotes = [];
                        coralExtensionRate.samplingResolution = 'annual';
                        coralExtensionRate.genus = exportCatalog.textdata{exportRow,5};
                        coralExtensionRate.units = 'cm per year';
                        coralExtensionRate.variableName = 'extensionRate';
                        coralExtensionRate.uncertainty = travelTotal_std(length(densityTotal):-1:1)/10;
                        coralExtensionRate.uncertaintyUnits = 'cm per yr';
                        coralExtensionRate.number = 2;
                        coralExtensionRate.values = travelTotal(length(densityTotal):-1:1)/10;
                        coralExtensionRate.missingValue = 'NaN';
                        coralExtensionRate.hasMaxValue = nanmax(coralExtensionRate.values);
                        coralExtensionRate.hasMinValue = nanmin(coralExtensionRate.values);
                        coralExtensionRate.hasMeanValue = nanmean(coralExtensionRate.values);
                        coralExtensionRate.hasMedianValue = nanmedian(coralExtensionRate.values);
                        coralExtensionRate.TSid = strcat(exportCore,'.coralExtensionRate');
                        measurementTable.coralExtensionRate = coralExtensionRate;
                        coralExtensionRateUncertainty = struct;
                        coralExtensionRateUncertainty.description = 'annual extension rate standard deviation';
                        coralExtensionRateUncertainty.primaryAgeColumn = 0;
                        coralExtensionRateUncertainty.proxy = [];
                        coralExtensionRateUncertainty.QCnotes = [];
                        coralExtensionRateUncertainty.samplingResolution = 'annual';
                        coralExtensionRateUncertainty.genus = exportCatalog.textdata{exportRow,5};
                        coralExtensionRateUncertainty.units = 'cm per year';
                        coralExtensionRateUncertainty.variableName = 'extensionRateStandardDeviation';
                        coralExtensionRateUncertainty.uncertainty = [];
                        coralExtensionRateUncertainty.uncertaintyUnits = 'cm per yr';
                        coralExtensionRateUncertainty.number = 3;
                        coralExtensionRateUncertainty.values = travelTotal_std(length(densityTotal):-1:1)/10;
                        coralExtensionRateUncertainty.missingValue = 'NaN';
                        coralExtensionRateUncertainty.hasMaxValue = nanmax(coralExtensionRateUncertainty.values);
                        coralExtensionRateUncertainty.hasMinValue = nanmin(coralExtensionRateUncertainty.values);
                        coralExtensionRateUncertainty.hasMeanValue = nanmean(coralExtensionRateUncertainty.values);
                        coralExtensionRateUncertainty.hasMedianValue = nanmedian(coralExtensionRateUncertainty.values);
                        coralExtensionRateUncertainty.TSid = strcat(exportCore,'.coralExtensionRateUncertainty');
                        measurementTable.coralExtensionRateUncertainty = coralExtensionRateUncertainty;
                        coralDensity = struct;
                        coralDensity.description = 'annual skeletal bulk density';
                        coralDensity.primaryAgeColumn = 0;
                        coralDensity.proxy = [];
                        coralDensity.QCnotes = [];
                        coralDensity.samplingResolution = 'annual';
                        coralDensity.genus = exportCatalog.textdata{exportRow,5};
                        coralDensity.units = 'g per cubic cm';
                        coralDensity.variableName = 'density';
                        coralDensity.uncertainty = [];
                        coralDensity.uncertaintyUnits = '';
                        coralDensity.number = 4;
                        coralDensity.values = densityTotal(length(densityTotal):-1:1);
                        coralDensity.missingValue = 'NaN';
                        coralDensity.hasMaxValue = nanmax(coralDensity.values);
                        coralDensity.hasMinValue = nanmin(coralDensity.values);
                        coralDensity.hasMeanValue = nanmean(coralDensity.values);
                        coralDensity.hasMedianValue = nanmedian(coralDensity.values);
                        coralDensity.TSid = strcat(exportCore,'.coralDensity');
                        measurementTable.coralDensity = coralDensity;
                        coralCalcificationRate = struct;
                        coralCalcificationRate.description = 'annual calcification rate';
                        coralCalcificationRate.primaryAgeColumn = 0;
                        coralCalcificationRate.proxy = [];
                        coralCalcificationRate.QCnotes = [];
                        coralCalcificationRate.samplingResolution = 'annual';
                        coralCalcificationRate.genus = exportCatalog.textdata{exportRow,5};
                        coralCalcificationRate.units = 'g per square cm per yr';
                        coralCalcificationRate.variableName = 'calcificationRate';
                        coralCalcificationRate.uncertainty = calcifTotal_std(length(densityTotal):-1:1)/10;
                        coralCalcificationRate.uncertaintyUnits = 'g per square cm per yr';
                        coralCalcificationRate.number = 5;
                        coralCalcificationRate.values = calcifTotal(length(densityTotal):-1:1)/10;
                        coralCalcificationRate.missingValue = 'NaN';
                        coralCalcificationRate.hasMaxValue = nanmax(coralCalcificationRate.values);
                        coralCalcificationRate.hasMinValue = nanmin(coralCalcificationRate.values);
                        coralCalcificationRate.hasMeanValue = nanmean(coralCalcificationRate.values);
                        coralCalcificationRate.hasMedianValue = nanmedian(coralCalcificationRate.values);
                        coralCalcificationRate.TSid = strcat(exportCore,'.coralCalcificationRate');
                        measurementTable.coralCalcificationRate = coralCalcificationRate;
                        coralCalcificationRateUncertainty = struct;
                        coralCalcificationRateUncertainty.description = 'annual calcification rate standard deviation';
                        coralCalcificationRateUncertainty.primaryAgeColumn = 0;
                        coralCalcificationRateUncertainty.proxy = [];
                        coralCalcificationRateUncertainty.QCnotes = [];
                        coralCalcificationRateUncertainty.samplingResolution = 'annual';
                        coralCalcificationRateUncertainty.genus = exportCatalog.textdata{exportRow,5};
                        coralCalcificationRateUncertainty.units = 'g per square cm per yr';
                        coralCalcificationRateUncertainty.variableName = 'calcificationRateStandardDeviation';
                        coralCalcificationRateUncertainty.uncertainty = [];
                        coralCalcificationRateUncertainty.uncertaintyUnits = 'g per square cm per yr';
                        coralCalcificationRateUncertainty.number = 6;
                        coralCalcificationRateUncertainty.values = calcifTotal_std(length(densityTotal):-1:1)/10;
                        coralCalcificationRateUncertainty.missingValue = 'NaN';
                        coralCalcificationRateUncertainty.hasMaxValue = nanmax(coralCalcificationRateUncertainty.values);
                        coralCalcificationRateUncertainty.hasMinValue = nanmin(coralCalcificationRateUncertainty.values);
                        coralCalcificationRateUncertainty.hasMeanValue = nanmean(coralCalcificationRateUncertainty.values);
                        coralCalcificationRateUncertainty.hasMedianValue = nanmedian(coralCalcificationRateUncertainty.values);
                        coralCalcificationRateUncertainty.TSid = strcat(exportCore,'.coralCalcificationRateUncertainty');
                        measurementTable.coralCalcificationRateUncertainty = coralCalcificationRateUncertainty;
                        paleoData = struct;
                        paleoData.measurementTable{1} = measurementTable;
                        lipd.paleoData{1} = paleoData;
                        lipd.archiveType = 'Coral';
                        lipd.collectionYear = strcat(num2str(this_year),'-',this_month);
                        lipd.createdBy = ['CoralCT user: ',saveFileName];
                        lipd.datasetId = exportCore;
                        lipd.dataSetName = exportCore;
                        lipd.datasetVersion = '1.0';
                        lipd.maxYear = max(year.values);
                        lipd.minYear = min(year.values);
                        lipd.notes = exportCatalog.textdata{exportRow,7};
                        lipd.originalDataUrl = this_cite;
                        pub = struct;
                        pub.altDataURL = '';
                        citationAuthor = struct('name',citation_author(1));
                        pub.author = citationAuthor;
                        %pub.author = citation_author(1);
                        pub.citation = this_bib;
                        pub.doi = this_cite;
                        pub.doiData = citation_doi{1};
                        numAuth = strsplit(citation_author{1},' and');
                        pub.firstAuthor = numAuth{1};
                        pub.title = citation_title{1};
                        pub.journal = citation_journal{1};
                        pub.pages = citation_pages{1};
                        pub.volume = citation_volume{1};
                        pub.number = citation_number{1};
                        pub.pubYear = citation_year{1};
                        pub.year = str2double(citation_year{1});
                        lipd.pub{1} = pub;
                        geo = struct;
                        geo.location = [];
                        geo.notes = [];
                        geo.siteName = exportCatalog.textdata{exportRow,3};
                        geo.latitude = exportCatalog.data(exportRow-1,3);
                        geo.meanLat = geo.latitude;
                        geo.longitude = exportCatalog.data(exportRow-1,4);
                        geo.meanLon = geo.longitude;
                        geo.elevation = -exportCatalog.data(exportRow-1,5);
                        geo.meanElev = geo.elevation;
                        lipd.geo = geo;
                        changelog = 'NA';
                        lipd.changelog = changelog;
                        lipd.lipdVersion = 1.3;
                        if ~isdeployed
                            addpath(fullfile(resourceRoot,'lipd_utilities'))
                            addpath(fullfile(resourceRoot,'lipd_utilities','jsonlab-1.0RC1'))
                            addpath(fullfile(resourceRoot,'lipd_utilities','jsonlab-1.0RC1','jsonlab'))
                        end
                        if ~exist(fullfile(selpath,'my_corals','datasets',exportRegion,exportCore,exportPart),'dir')
                            mkdir(fullfile(selpath,'my_corals','datasets',exportRegion,exportCore,exportPart))
                        end
                        writeLiPDFile(lipd,fullfile(selpath,'my_corals','datasets',exportRegion,exportCore,exportPart))
                    catch lipdFailure
                    rethrow(lipdFailure)
                    end
                %end
            end
        end

    end

lblOpeningError = coralUi(@uicontrol,figscale,12,UserFig,'Style','text','String',' ','Position',figscale*[200,150,500,20],...
    'BackgroundColor',themeColor2,'FontSize',fsize1-4,'FontName','Arial','Units','normalized','Visible','off');

set(UserFig,'Visible','on')
%pause(0.1)

end

function tf = coralDemoName(name)
tf = ischar(name) && isrow(name) && any(strcmp(name,compose('TestUser%d',1:10)));
end

function cols = coralDemoRoster(net,folder)
% The sample CSV contains five plain fields per row. Ignore its header
% and any account other than the ten documented shared usernames.
mget(net,'user_directory_names.csv',folder);
file = fullfile(folder,'user_directory_names.csv');
cleanup = onCleanup(@()delete(file));
rows = coralReadTable(file,5);
rows = rows(cellfun(@coralDemoName,rows(:,1)),:);
assert(~isempty(rows) && numel(unique(rows(:,1)))==size(rows,1), ...
    'CoralCT:Account','The sample user list is missing or ambiguous.')
cols = num2cell(rows,1);
end

function tf = coralDemoMatch(cols,name,entered)
tf = false;
if ~coralDemoName(name) || ~ischar(entered) || isempty(entered) || ~isrow(entered), return, end
row = find(strcmp(cols{1},name));
tf = isscalar(row) && strcmp(cols{2}{row},entered);
end

function rgb = coralPublicIcon(kind)
% Use a four-way arrow for pan and magnifiers for zoom.
[x,y] = meshgrid(-15:15);
if strcmp(kind,'pan')
    a = max(abs(x),abs(y)); b = min(abs(x),abs(y));
    ink = a<=14 & (b<=1 | (a>=9 & b<=14-a));
else
    radius = hypot(x+3,y+3);
    ink = (radius>=8 & radius<=10) | (abs(x-y)<=2 & x>=4 & y>=4 & x+y<=26) | ...
          (abs(y+3)<=1 & abs(x+3)<=5);
    if strcmp(kind,'in'), ink = ink | (abs(x+3)<=1 & abs(y+3)<=5); end
end
rgb = repmat(double(~ink),[1 1 3]);
end
function [volume,horizontalMM,verticalMM,notice] = coralReadCT(scanRoot,flipSetting,regionalScale,report,resolveSpacing)
% Sort the headers only. Decode each selected plane once, directly into its
% final viewer location. Keep the historical transpose, flip and precision.
if nargin<5, resolveSpacing = []; end
g = coralStack(scanRoot,false,report,resolveSpacing);
notice = g.notice;
if nargout<4 && ~isempty(notice), fprintf(2,'%s\n',notice), end
horizontalMM = g.pitch(1);
verticalMM = g.pitch(3);
count = numel(g.paths);
indices = 1:count;
if flipSetting~=1, indices = count:-1:1; end
if regionalScale, storage = 'double'; else, storage = 'single'; end
volume = zeros(g.size(2),g.size(1),count,storage);
lastReport = tic;
for k = 1:count
    ix = indices(k);
    plane = single(dicomread(g.paths{ix}));
    slope = g.scale(1,ix);
    if regionalScale
        plane = (double(plane).*slope)*(4000/(slope*255))-1000;
    else
        plane = plane.*slope + g.scale(2,ix);
    end
    volume(:,:,k) = plane.';
    if mod(k,16)==0 && k<count && toc(lastReport)>=1
        report(.7+.3*k/count)
        lastReport = tic;
    end
end
report(1)
end

function g = coralStack(root,prep,report,resolveSpacing)
% Prepare a single ordering for paths, physical locations and headers.
if nargin<4, resolveSpacing = []; end
root = char(root);
files = dir(root);
folders = {files([files.isdir]).name};
folders(startsWith(folders,'.') | strcmpi(folders,'__MACOSX')) = [];
if prep
    % Prior exports must never be folded back into a new export.
    folders(~cellfun('isempty',regexpi(folders,'^(cropped|resized|rotated)(_[0-9]+)?$','once'))) = [];
end
roots = [{root} fullfile(root,folders)];
groups = cell(size(roots));
for k = 1:numel(roots)
    list = dir(roots{k});
    names = {list(~[list.isdir]).name};
    names(startsWith(names,'._')) = [];
    chosen = endsWith(names,'.dcm','IgnoreCase',true);
    if prep && ~any(chosen), chosen = endsWith(names,'.ima','IgnoreCase',true); end
    if prep && ~any(chosen), chosen = endsWith(names,'.bmp','IgnoreCase',true); end
    if any(chosen), groups{k} = fullfile(roots{k},names(chosen)); end
end
separateFolders = nnz(~cellfun('isempty',groups))>1;
paths = [groups{:}];
n = numel(paths);
if ~n, error('CoralCT:NoDicoms','No DICOM images found in the selected folder or its immediate subfolders.'), end
slice = NaN(1,n); instance = slice; sep = slice;
origin = NaN(3,n); scale = NaN(2,n);
ids = repmat({''},1,n); heads = cell(1,n);
orient = []; notes = {};
lastReport = tic;
for k = 1:n
    d = dicominfo(paths{k});
    if prep, heads{k} = d; end
    if ~isfield(d,'PixelSpacing') || numel(d.PixelSpacing)<2 || ...
            any(~isfinite(d.PixelSpacing(:)) | d.PixelSpacing(:)<=0)
        error('CoralCT:Geometry','The scan does not specify valid pixel spacing in millimeters.')
    end
    if k==1
        dims = double([d.Height d.Width]);
        xy = double(reshape(d.PixelSpacing(1:2),1,2));
    end
    if ~isequal(dims,double([d.Height d.Width])) || ...
            any(abs(double(reshape(d.PixelSpacing(1:2),1,2))-xy)>1e-5) || ...
            (isfield(d,'NumberOfFrames') && ~isempty(d.NumberOfFrames) && d.NumberOfFrames~=1)
        error('CoralCT:Geometry','DICOM dimensions or spacing vary. Select one series of single-frame images.')
    end
    scale(:,k) = [coralTagNumber(d,'RescaleSlope',1);coralTagNumber(d,'RescaleIntercept',0)];
    if scale(1,k)==0, error('CoralCT:Geometry','A DICOM intensity slope is zero.'), end
    slice(k) = coralTagNumber(d,'SliceLocation',NaN);
    instance(k) = coralTagNumber(d,'InstanceNumber',NaN);
    sep(k) = abs(coralTagNumber(d,'SpacingBetweenSlices',NaN));
    if isfield(d,'SeriesInstanceUID'), ids{k} = char(d.SeriesInstanceUID); end
    if isfield(d,'ImagePositionPatient') && numel(d.ImagePositionPatient)==3
        origin(:,k) = d.ImagePositionPatient(:);
    end
    if isfield(d,'ImageOrientationPatient') && numel(d.ImageOrientationPatient)==6
        dirs = reshape(double(d.ImageOrientationPatient),3,2);
        if all(isfinite(dirs(:))) && norm(dirs'*dirs-eye(2),'fro')<1e-3
            if isempty(orient), orient = dirs; end
            if any(abs(orient(:)-dirs(:))>1e-4)
                error('CoralCT:Geometry','Image orientation varies within this stack. Select one parallel series.')
            end
        end
    end
    if mod(k,16)==0 && toc(lastReport)>=1
        report(.7*k/n)
        lastReport = tic;
    end
end
if any(abs(scale-scale(:,1))>1e-9,'all')
    if prep
        error('CoralCT:Geometry','This stack needs separate intensity calibration per slice. Prepare one calibration at a time.')
    end
    notes{end+1} = 'Rescale values differ. CoralCT applied each plane''s own calibration.';
end
uids = unique(ids(~cellfun('isempty',ids)));
if prep && separateFolders && (numel(uids)~=1 || any(cellfun('isempty',ids)))
    error('CoralCT:Geometry','Multiple image folders found. Select the folder containing just the desired series.')
end
if numel(uids)>1 && numel(uids)<n
    if prep, error('CoralCT:Geometry','Multiple DICOM series found. Select just one series.'), end
    notes{end+1} = 'Multiple series identifiers were found. Verify that these files belong together.';
end
if abs(diff(xy))>1e-5
    notes{end+1} = sprintf('Row and column sizes are %g and %g mm. The viewer assumes square pixels of %g mm. Regrid before quantitative use.',xy,xy(1));
end
if isempty(orient)
    orient = [1 0; 0 1; 0 0];
    varied = find(max(origin,[],2)-min(origin,[],2)>1e-5);
    if isscalar(varied) && varied~=3 && all(isfinite(origin),'all')
        orient = circshift(orient,varied,1);
        notes{end+1} = 'Orientation missing. Inferred the slice axis from the varying patient position coordinate.';
    end
end
normal = cross(orient(:,1),orient(:,2)); normal = normal/norm(normal);
projected = normal'*origin;
hasPosition = all(isfinite(projected)) && range(projected)>1e-6;
hasLocation = all(isfinite(slice)) && range(slice)>1e-6;
% Preserve SliceLocation order for legacy annotations. Patient-plane
% projections resolve oblique spacing when raw Z is not the normal.
if hasLocation && (~hasPosition || numel(unique(slice))>=numel(unique(projected)))
    position = slice;
elseif hasPosition
    position = projected;
elseif all(isfinite(instance)) && range(instance)>0
    % InstanceNumber is an ordinal only. Never use it as millimeters.
    [~,~,ranks] = unique(instance);
    if all(isfinite(sep) & sep>0) && range(sep)<1e-4
        pitch = median(sep);
        notes{end+1} = sprintf('No distinct slice coordinates. Ordered by instance number and used SpacingBetweenSlices (%g mm).',pitch);
    elseif ~isempty(resolveSpacing)
        pitch = resolveSpacing();
        if isempty(pitch) || ~isscalar(pitch) || ~isreal(pitch) || ~isfinite(pitch) || pitch<=0
            error('CoralCT:Geometry','No verified slice interval was supplied. Canceled without saving.')
        end
        fprintf('CoralCT ordered by instance number with user-specified center spacing %g mm.\n',pitch)
    else
        error('CoralCT:Geometry','There are no physical slice coordinates or verified center-to-center spacings in millimeters.')
    end
    position = (reshape(ranks,1,[])-1)*pitch;
else
    error('CoralCT:Geometry',['Cannot establish physical slice spacing. Supply distinct slice locations ' ...
        'or patient positions, or instance numbers with SpacingBetweenSlices in mm.'])
end
[~,idx] = unique(position,'stable');
if numel(idx)<2, error('CoralCT:Geometry','At least two distinct planes are needed to establish CT geometry.'), end
if numel(idx)<n
    notes{end+1} = sprintf('Kept the first image at each repeated position. Omitted %d duplicates.',n-numel(idx));
end
oldSteps = diff(position(idx));
if any(abs(oldSteps-median(oldSteps))>1e-4)
    [~,order] = sort(position(idx)); idx = idx(order);
end
% Measure only after sorting and duplicate removal. Retain descending
% acquisitions and keep the physical sign separate from the pitch.
loc = position(idx);
step = median(diff(loc));
dz = abs(step);
if ~isfinite(dz) || dz<=0, error('CoralCT:Geometry','Unable to resolve distinct slice centers.'), end
if abs(abs(median(oldSteps))-dz)>1e-4
    fprintf('CoralCT reordered slices. Slice interval from ordered headers is %g mm.\n',dz)
end
if any(abs(diff(loc)-step)>1e-4)
    if prep, error('CoralCT:Geometry','Nonuniform slice spacing. Resolve gaps before preparing this stack.'), end
    notes{end+1} = sprintf('Nonuniform slice spacing. The viewer uses a median of %g mm. Verify gaps before measuring.',dz);
end
if hasPosition
    shifts = origin(:,idx)-origin(:,idx(1));
    delta = projected(idx)-projected(idx(1));
    forward = sign(delta(end)); if forward==0, forward=sign(step); end
    if any(abs(shifts-normal*delta)>1e-3,'all') || any(abs(delta-forward*abs(loc-loc(1)))>1e-3)
        if prep, error('CoralCT:Geometry','Slice coordinates disagree with image plane positions. Check the source geometry.'), end
        notes{end+1} = 'Slice locations and patient geometry disagree. Check for offset or tilted slices before measuring.';
    end
    first = origin(:,idx(1));
else
    forward = sign(step);
    first = normal*loc(1);
    if all(isfinite(origin(:,idx(1))))
        base = origin(:,idx(1)); first = base+normal*(loc(1)-normal'*base);
    end
end
g.paths = paths(idx); g.headers = heads(idx); g.size = [dims numel(idx)];
g.scale = scale(:,idx); g.loc = loc; g.pitch = [xy dz];
g.dirs = [orient(:,2) orient(:,1) normal*forward]; g.first = first;
g.notice = strjoin(notes,newline);
end

function x = coralTagNumber(d,key,missing)
x = missing;
if ~isfield(d,key) || isempty(d.(key)), return, end
x = d.(key);
if ischar(x) || isstring(x), x = str2double(x); end
if ~isscalar(x) || ~isnumeric(x) || ~isfinite(x)
    error('CoralCT:Geometry','Invalid DICOM value for %s.',key)
end
x = double(x);
end

function spacing = coralAskSpacing()
reply = inputdlg({sprintf(['No physical slice spacing in the headers. Verify the planes are consecutive by instance number.\n' ...
    'Enter the verified center-to-center interval in mm, or cancel.'])},'Verify center spacing',[1 78],{''});
spacing = [];
if ~isempty(reply), spacing = str2double(strtrim(reply{1})); end
end

function reused = reuseViewDicoms(sourceDir, destination, server, serverNumber)
% Only publish a complete image tree. Never copy local observer analyses.
reused = false;
archive = fullfile(sourceDir,'dicoms.zip');
images = fullfile(sourceDir,'dicoms');
if ~isfile(archive) || ~isfolder(images) || isfolder(destination)
    return
end
stage = tempname(fileparts(destination));
try
    if serverNumber == 3
        listing = dir(server,'dicomFolder');
    else
        listing = dir(server);
    end
    remote = listing(strcmp({listing.name},'dicoms.zip'));
    local = dir(archive);
    if ~isscalar(remote) || ~isscalar(local) || ~isequal(double(remote.bytes),double(local.bytes))
        return
    end

    % Read the central directory without decompressing the image data.
    zipFile = java.util.zip.ZipFile(archive);
    closeArchive = onCleanup(@() zipFile.close());
    entries = zipFile.entries();
    paths = cell(zipFile.size(),1);
    sizes = zeros(size(paths));
    count = 0;
    while entries.hasMoreElements()
        entry = entries.nextElement();
        if entry.isDirectory(), continue, end
        name = char(entry.getName());
        parts = strsplit(name,'/');
        if any(strcmp(parts,'__MACOSX')) || startsWith(parts{end},'._') || ...
                strcmp(parts{end},'.DS_Store') || endsWith(name,'.mat','IgnoreCase',true) || ...
                strcmpi(parts{end},'CoreMetaData.csv')
            continue
        end
        if any(ismember(parts,{'','.','..'})) || any(ismember(name,'\:*?'))
            return
        end
        count = count+1;
        paths{count} = fullfile(parts{:});
        sizes(count) = entry.getSize();
        src = java.io.File(images,paths{count});
        if ~src.isFile() || src.length() ~= sizes(count)
            return
        end
    end
    if count == 0, return, end

    mkdir(stage);
    options = javaArray('java.nio.file.CopyOption',0);
    for k = 1:count
        src = java.io.File(images,paths{k});
        dst = java.io.File(stage,paths{k});
        parent = dst.getParentFile();
        if ~parent.isDirectory(), parent.mkdirs(); end
        java.nio.file.Files.copy(src.toPath(),dst.toPath(),options);
        if dst.length() ~= sizes(k)
            error('CoralCT:IncompleteCopy','Incomplete local image copy.')
        end
    end
    movefile(stage,destination);
    reused = true;
catch err
    if isfolder(stage), rmdir(stage,'s'); end
    fprintf('Local image reuse failed (%s). Downloading scan.\n',err.message);
end
end

function result = coralIntervalMean(X,mask,upper,lower)
% Inclusive endpoints, NaN omission and sample order match X(fullMask==1).
% Only consider covered columns. Preserve empty and reversed intervals.
upper = lower+(upper-lower);
idx = find(~isnan(upper) & upper~=0 & lower<=upper);
lo = lower(idx);
hi = upper(idx);
if any(lo<1 | hi>size(X,3) | lo~=floor(lo) | hi~=floor(hi))
    error('CoralCT:LayerRange','Invalid band layer index.')
end
if isempty(idx)
    result = NaN;
    return
end
samples = zeros(sum(hi-lo+1),1,'like',X);
stride = size(X,1)*size(X,2);
count = 0;
for layer = min(lo):max(hi)
    vox = idx(lo<=layer & hi>=layer) + (layer-1)*stride;
    vox = vox(mask(vox)==1);
    n = numel(vox);
    samples(count+1:count+n) = X(vox);
    count = count+n;
end
result = nanmean(samples(1:count,1));
end

function [labels,matFiles] = observerCatalog(dirInit,corName,secName)
% One undated map per observer, even when several growth CSVs remain.
labels = cell(1,0);
matFiles = labels;
core = char(corName);
section = char(secName);
if isempty(dirInit) || isempty(core), return, end
if isfield(dirInit,'isdir'), dirInit = dirInit(~[dirInit.isdir]); end
names = {dirInit.name};
suffix = ['_' core];
if ~isempty(section), suffix = [suffix '_' section]; end
suffix = [suffix '.mat'];

% Match the entire username and the exact case-sensitive map basename in
% this section. Do not assume a particular locale for the date string.
for k = 1:numel(names)
    token = regexp(char(names{k}),'^calcification_output_(.+)_[^_]*[0-9][^_]*\.csv$','tokens','once');
    if isempty(token), continue, end
    user = token{1};
    file = [user suffix];
    if any(file < 32) || any(ismember(file,'/\:*?"<>|[]{}')) || ...
            ~strcmp(strtrim(user),user) || any(strcmp(user,{'.','..'}))
        continue
    end
    if any(strcmp(names,file)) && ~any(strcmp(labels,user))
        labels{end+1} = user; %#ok<AGROW>
        matFiles{end+1} = file; %#ok<AGROW>
    end
end
[~,order] = sort(lower(string(labels)));
labels = labels(order);
matFiles = matFiles(order);
end

function coralShowActions(menuHandle,prompt,items,includeBulk)
% Only the displayed labels include a prompt and optional bulk action.
% Keep the original arrays intact for file lookup and permission checks.
labels = items(:);
if includeBulk
    labels = [{'Download all'};labels];
end
set(menuHandle,'Value',1,'UserData',1,'String',[{prompt};labels],'Visible','on')
end

function item = coralActionIndex(menuHandle)
% Start on a prompt so choosing the first real item changes Value, even
% for a singleton list. Clicking the prompt later leaves the selection intact.
item = menuHandle.Value - 1;
if item == 0
    menuHandle.Value = menuHandle.UserData;
else
    menuHandle.UserData = menuHandle.Value;
end
end

function allowed = canViewSection(directory,idx,login,administrator)
% idx is a numeric row. Never use the author of a band map for authorization.
allowed = false;
if ~isscalar(idx) || ~isnumeric(idx) || ~isfinite(idx) || idx < 1 || ...
        idx ~= fix(idx) || idx > size(directory.data,1) || ...
        idx+1 > size(directory.textdata,1) || size(directory.data,2)<9 || ...
        size(directory.textdata,2)<6 || ...
        ~(ischar(login) || (isstring(login) && isscalar(login) && ~ismissing(login)))
    return
end
login=char(login);
if isempty(strtrim(login)) || ~isrow(login), return, end
owners=directory.textdata{idx+1,6};
allowed=directory.data(idx,9)==1 || strcmp(login,administrator) || ...
    (ischar(owners) && any(strcmp(login,strtrim(strsplit(owners,'//')))));
end

function rowNumber = coralDirectoryRow(directory,core,section,~)
% Names and empty section labels are literal, even for single-section scans.
rows=find(strcmp(directory.textdata(2:end,1),core) & ...
          strcmp(directory.textdata(2:end,2),section))+1;
if ~isscalar(rows) || isempty(core)
    error('CoralCT:InvalidSection','The selected scan is missing or ambiguous. Sign in again and verify its section.')
end
rowNumber=rows;
end

function coralFigureFonts(fig)
% On Mac, R2025a increased points-to-pixel scaling from 72 to 96 dpi.
% Set defaults on this window only, before constructing its children.
if ismac && ~isMATLABReleaseOlderThan('R2025a')
    set(fig,'DefaultUicontrolFontUnits','pixels',...
        'DefaultAxesFontUnits','pixels','DefaultTextFontUnits','pixels')
end
end

function button = coralToolButton(fig,scale,x,rgb,color,visible,action,tip)
% The old 20-pixel image could overflow its button on a small display.
% Use the native icon renderer on modern desktops, reserving a padded hit area.
if ~isMATLABReleaseOlderThan('R2025a')
    side = max(20,round(27*scale));
    iconSide = min(24,side-8);
    button = uibutton(fig,'push','Text','','Position',...
        [round((x+10)*scale-side/2),round(620*scale-side/2),side,side],...
        'Icon',imresize(rgb,[iconSide iconSide]),'BackgroundColor',color,...
        'Tooltip',tip,'ButtonPushedFcn',action,'Visible',visible);
else
    button = uicontrol(fig,'Style','pushbutton','String',' ',...
        'Position',scale*[x,610,20,20],'Units','normalized',...
        'BackgroundColor',color,'TooltipString',tip,'Callback',action,...
        'Visible',visible,'CData',imresize(rgb,[20 20]));
end
end

function map = readObserverMap(path,geometry)
% Cache just the sparse clicks in the observer's ORIGINAL coordinate frame.
% No saved display settings, editing state or global variables are imported.
fields = whos('-file',path);
bandField = fields(strcmp({fields.name},'userBands'));
numericTypes = {'double','single','uint16','int16','uint32','int32','uint8','int8'};
if isempty(bandField) || ~ismember(bandField.class,numericTypes)
    error('CoralCT:InvalidMap','Missing or invalid band coordinates.')
end
angle = 0;
angleField = fields(strcmp({fields.name},'x_ang'));
if ~isempty(angleField) && geometry.ct
    if ~ismember(angleField.class,numericTypes) || prod(angleField.size) ~= 1
        error('CoralCT:InvalidMap','Invalid map rotation.')
    end
    rotation = load(path,'x_ang');
    angle = double(rotation.x_ang);
    if ~isreal(angle) || ~isfinite(angle)
        error('CoralCT:InvalidMap','Invalid map rotation.')
    end
end
dims = bandField.size;
if (geometry.ct && (numel(dims)>3 || ~isequal(dims(1:2),[geometry.rows geometry.cols]))) || ...
        (~geometry.ct && (numel(dims)~=2 || dims(1)~=geometry.cols))
    error('CoralCT:InvalidMap','Map dimensions do not match this scan.')
end
data = load(path,'userBands');
if ~isreal(data.userBands)
    error('CoralCT:InvalidMap','Invalid band coordinates.')
end
if geometry.ct
    clicks = reshape(data.userBands,geometry.rows*geometry.cols,[]);
else
    clicks = data.userBands;
end
[location,band,depth] = find(clicks);
if isempty(depth) || any(~isfinite(depth) | depth<0 | depth>geometry.layers)
    error('CoralCT:InvalidMap','Empty map or out-of-range band coordinates.')
end
map.angle = angle;
map.clicks = sparse(location,band,double(depth),size(clicks,1),max(band));
if geometry.ct && any(strcmp({fields.name},'coralClickSources'))
    extra = coralReadSources(path,geometry.layers);
    native = coralCapture(data.userBands,angle,extra);
    map.points = native.points;
    map.capacity = native.shape(3);
end
end

function [traces,clicks] = observerTraces(map,g,slab,angle)
% Reproduce CoralCT's nearest-neighbor rotation, linear interpolation and
% depth convention. Evaluate only the current slab, never a full 3-D grid.
clicks = map.clicks;
if g.ct && isfield(map,'points')
    clicks = coralProject(map.points,[g.rows g.cols map.capacity],angle);
elseif g.ct && mod(angle-map.angle,360)~=0
    % Rotate a single index plane instead of resampling each band in turn.
    % Two planes let imrotate3 use the same crop/origin even for one band.
    index = reshape(1:g.rows*g.cols,g.rows,g.cols);
    index = imrotate3(cat(3,index,index),angle-map.angle,[0 0 1], ...
        'nearest','crop','FillValues',0);
    source = index(:,:,1);
    target = find(source);
    [p,b,z] = find(clicks(source(target),:));
    clicks = sparse(target(p),b,z,g.rows*g.cols,size(clicks,2));
end
parts = cell(1,size(clicks,2));
for n = 1:size(clicks,2)
    [loc,~,z] = find(clicks(:,n));
    if numel(loc)<2, continue, end
    if g.ct
        [r,c] = ind2sub([g.rows g.cols],loc);
        if slab<min(c) || slab>max(c), continue, end
        x = (min(r):max(r))';
        if numel(x)<2, continue, end
        if all(c==slab)
            % A trace defined only in this plane has no 2-D triangulation.
            depth = interp1(r,z,x,'linear');
        elseif numel(loc)>=3 && rank([r-r(1),c-c(1)])==2
            depth = griddata(r,c,z,x,repmat(slab,size(x)),'linear');
        else
            continue
        end
        y = g.layers-round(depth);
    else
        x = loc;
        y = z;
    end
    if nnz(isfinite(y))<2, continue, end
    % NaNs separate bands and retain gaps outside the interpolation hull.
    parts{n} = [x*g.dx,y*g.dz,repmat(n,numel(x),1); NaN NaN NaN];
end
traces = [nan(1,3);vertcat(parts{:})];
end

function viewer = newObserverViewer(fig,ax,labels,fetch,g,scale,fontSize)
% One private cache per open scan. Only a selection can trigger a download.
% fetch(index) is bound to the authorized section, never to a user-supplied path.
maps = cell(size(labels));
curves = cell(size(labels));
supportEnabled = false;
mapLimits = coralQCLimits();
plottedClicks = cell(size(labels));
lastPlane = nan(numel(labels),2);
selected = [0 0];
slab = 1;
angle = 0;
colors = [1 .78 .18; .16 .94 1];
styles = {'-','--'};
captions = {'A   Solid','B   Dashed overlay'};
emptyLabels = {'No bands','No overlay'};
tag = 'CoralCTObserverTrace';
controls = gobjects(1,7);
for slot = 1:2
    left = 50+(slot-1)*310;
    controls(slot) = coralUi(@uicontrol,scale,14,fig,'Style','text','String',captions{slot}, ...
        'Position',scale*[left 752 285 22],'Units','normalized','FontSize',fontSize, ...
        'HorizontalAlignment','left','FontWeight','bold', ...
        'BackgroundColor','k','ForegroundColor',colors(slot,:));
    controls(slot+2) = coralUi(@uicontrol,scale,14,fig,'Style','popupmenu', ...
        'Position',scale*[left 717 285 32],'Units','normalized', ...
        'String',[emptyLabels(slot) labels],'Value',1,'FontSize',fontSize, ...
        'Tag',sprintf('Observer%d',slot),'Callback',@selectMap, ...
        'UserData',slot,'Interruptible','off','BusyAction','cancel');
end
controls(5) = coralUi(@uicontrol,scale,13,fig,'Style','checkbox','String','Band numbers', ...
    'Position',scale*[690 745 170 29],'Units','normalized','FontSize',fontSize, ...
    'BackgroundColor','k','ForegroundColor','w','Value',1,'Callback',@redraw);
controls(6) = coralUi(@uicontrol,scale,13,fig,'Style','checkbox','String','Show bands', ...
    'Position',scale*[690 713 170 29],'Units','normalized','FontSize',fontSize, ...
    'BackgroundColor','k','ForegroundColor','w','Value',1,'Callback',@redraw);
controls(7) = coralUi(@uicontrol,scale,13,fig,'Style','text','String','', ...
    'Position',scale*[50 683 1010 24],'Units','normalized','FontSize',fontSize, ...
    'BackgroundColor','k','ForegroundColor',[.78 .84 .89],'HorizontalAlignment','left');
viewer.refresh = @refresh;
viewer.enable = @enable;
viewer.close = @closeViewer;
viewer.primary = @primary;
viewer.support = @changeSupport;
enable('on')

    function changeSupport(value,limits)
        supportEnabled = logical(value);
        mapLimits = limits;
        redraw()
    end
    function enable(value)
        if ~isgraphics(controls(1)), return, end
        set(controls(3:6),'Enable',value)
        if isempty(labels)
            set(controls(3:6),'Enable','off')
        elseif numel(labels)==1
            set(controls(4),'Enable','off')
        end
    end

    function selectMap(src,~)
        side = src.UserData;
        choice = src.Value-1;
        old = selected;
        enable('off')
        restore = onCleanup(@() enable('on'));
        try
            if choice>0 && isempty(maps{choice})
                controls(7).String = 'Loading band map...';
                drawnow nocallbacks
                maps{choice} = fetch(choice);
            end
            selected(side) = choice;
            if choice>0 && selected(3-side)==choice
                % Selecting the opposite map swaps the slots, never duplicates it.
                selected(3-side) = old(side);
            end
            if choice>0, controls(6).Value = 1; end
            redraw()
        catch problem
            selected = old;
            if ~isgraphics(controls(1)), return, end
            redraw()
            if strcmp(problem.identifier,'CoralCT:InvalidMap')
                controls(7).String = problem.message;
            else
                controls(7).String = 'Could not open that map. Previous selection restored. Select it again to retry.';
            end
        end
        for k = 1:2
            controls(k+2).Value = selected(k)+1;
        end
    end

    function refresh(newSlab,newAngle)
        slab = newSlab;
        angle = newAngle;
        redraw()
    end

    function redraw(varargin)
        if ~isgraphics(ax) || ~isgraphics(controls(1)), return, end
        % Compute before replacing the previous plot so failed loads are reversible.
        if controls(6).Value
            for index = selected(selected>0)
                if ~isequal(lastPlane(index,:),[slab angle])
                    [curves{index},plottedClicks{index}] = observerTraces(maps{index},g,slab,angle);
                    lastPlane(index,:) = [slab angle];
                end
            end
        end
        delete(findall(ax,'Tag',tag))
        if isempty(labels)
            controls(7).String = 'No processed band maps available for this scan.';
        elseif ~any(selected)
            controls(7).String = 'Select an observer in A. Use B to compare a second map on this image.';
        elseif ~controls(6).Value
            controls(7).String = 'Band maps hidden. Check Show bands to restore the comparison.';
        else
            status = {};
            for side = find(selected>0)
                data = curves{selected(side)};
                code = char('A'+side-1);
                if supportEnabled
                    coralPlotSupport(ax,plottedClicks{selected(side)},g,slab,data,mapLimits,styles{side},tag)
                else
                    line(ax,data(:,1),data(:,2),'Color',colors(side,:), ...
                        'LineStyle',styles{side},'LineWidth',1.2,'Tag',tag, ...
                        'HitTest','off','PickableParts','none','Clipping','on');
                end
                visible = data(:,1)>=ax.XLim(1) & data(:,1)<=ax.XLim(2) & ...
                    data(:,2)>=ax.YLim(1) & data(:,2)<=ax.YLim(2);
                ids = unique(data(visible,3));
                status{end+1} = sprintf('%s   %d bands in view',code,numel(ids)); %#ok<AGROW>
                if controls(5).Value
                    for id = ids'
                        points = find(visible & data(:,3)==id);
                        fraction = .5;
                        if all(selected), fraction = .25+.5*(side-1); end
                        at = points(1+round(fraction*(numel(points)-1)));
                        text(ax,data(at,1),data(at,2),num2str(id),'Color',colors(side,:), ...
                            'Tag',tag,'Clipping','on','HitTest','off','PickableParts','none', ...
                            'FontSize',max(8,fontSize-1),'HorizontalAlignment','center', ...
                            'VerticalAlignment','bottom','FontWeight','bold');
                    end
                end
            end
            controls(7).String = strjoin(status,'     |     ');
        end
    end

    function xy = primary()
        xy = zeros(0,2);
        if selected(1)>0 && controls(6).Value
            xy = curves{selected(1)}(:,1:2);
        end
    end

    function closeViewer()
        maps = {};
        curves = {};
        plottedClicks = {};
        delete(controls(isgraphics(controls)))
    end
end

function frame = coralCapture(U,angle,extra)
% Maintain exact native click samples. One row per stored point, with
% [in-plane linear index, band, depth, angle at which it was authored].
% A legacy raster and its accompanying x_ang are always authoritative.
shape = [size(U,1) size(U,2) size(U,3)];
current = coralSparseBands(U);
[loc,b,z] = find(current);
points = [loc b z repmat(double(angle),numel(z),1)];
if nargin>2 && ~isempty(extra) && isa(extra,'double') && isreal(extra) && ...
        ~issparse(extra) && ismatrix(extra) && size(extra,2)==4 && all(isfinite(extra(:))) && ...
        all(extra(:,1)>=1 & extra(:,1)<=prod(shape(1:2)) & extra(:,1)==fix(extra(:,1))) && ...
        all(extra(:,2)>=1 & extra(:,2)<=shape(3) & extra(:,2)==fix(extra(:,2))) && ...
        all(extra(:,3)>0 & extra(:,3)==fix(extra(:,3))) && numel(unique(extra(:,4)))<=1000 && ...
        size(unique(extra(:,[1 2 4]),'rows'),1)==size(extra,1)
    % Ignore auxiliary coordinates if a legacy application edited the MAT.
    if isequal(coralProject(extra,shape,angle),current)
        points = extra;
    end
end
frame = struct('points',points,'shape',shape,'type',class(U), ...
    'authored',double(angle),'view',double(angle),'raster',current);
end

function S = coralSparseBands(U)
if isa(U,'double')
    S = sparse(reshape(U,size(U,1)*size(U,2),size(U,3)));
else
    [p,b,z] = find(reshape(U,size(U,1)*size(U,2),size(U,3)));
    S = sparse(p,b,double(z),size(U,1)*size(U,2),size(U,3));
end
end

function [S,ids,dest] = coralProject(points,shape,target)
% Rotate one lookup plane per native angle, never a history of resampled
% rasters. Shared pixel footprints use the most recently committed point.
n = prod(shape(1:2));
if isempty(points)
    S = sparse(n,shape(3)); ids = []; dest = []; return
end
angles = unique(points(:,4));
sourceIds = cell(numel(angles),1);
positions = sourceIds;
for k = 1:numel(angles)
    group = find(points(:,4)==angles(k));
    turn = target-angles(k);
    if turn==0
        sourceIds{k} = group;
        positions{k} = points(group,1) + n*(points(group,2)-1);
    else
        index = reshape(1:n,shape(1),shape(2));
        index = imrotate3(cat(3,index,index),turn,[0 0 1],'nearest','crop','FillValues',0);
        plane = index(:,:,1);
        valid = find(plane);
        native = sparse(points(group,1),points(group,2),group,n,shape(3));
        [p,b,origin] = find(native(plane(valid),:));
        sourceIds{k} = origin(:);
        positions{k} = valid(p) + n*(b-1);
    end
end
ids = vertcat(sourceIds{:});
dest = vertcat(positions{:});
if numel(angles)>1
    [~,order] = sort(ids);
    [occupied,last] = unique(dest(order),'last');
    owners = ids(order(last));
else
    occupied = dest;
    owners = ids;
end
[p,b] = ind2sub([n shape(3)],occupied);
S = sparse(p,b,points(owners,3),n,shape(3));
end

function [U,frame] = coralRaster(frame,angle)
% The native points and their angles do not change on view-only operations.
if frame.view~=angle
    frame.raster = coralProject(frame.points,frame.shape,angle);
    frame.view = angle;
end
if strcmp(frame.type,'double')
    U = reshape(full(frame.raster),frame.shape);
else
    U = zeros(frame.shape,frame.type);
    [p,b,z] = find(frame.raster);
    U(p+(b-1)*size(frame.raster,1)) = z;
end
end

function frame = coralCommit(frame,U,angle)
% Consume changes only on actual edits. Preserve untouched source samples,
% including ones that are clipped or unsampled in this particular view.
assert(frame.view==angle,'The editable raster and viewing angle must agree.')
current = coralSparseBands(U);
if size(current,2) > size(frame.raster,2)
    frame.raster = [frame.raster sparse(size(current,1),size(current,2)-size(frame.raster,2))];
    frame.shape(3) = size(current,2);
end
assert(isequal(size(current),size(frame.raster)),'Unexpected change in band array dimensions.')
if isequal(current,frame.raster), return, end
[~,ids,dest] = coralProject(frame.points,frame.shape,angle);
changed = find(current~=frame.raster);
discard = unique(ids(ismember(dest,changed)));
% If a native sample appeared in two cells and just one was changed,
% preserve both requested values in the new authored frame.
affected = unique([changed(:);dest(ismember(ids,discard))]);
existing = frame.points(:,1) + size(current,1)*(frame.points(:,2)-1);
replace = find(frame.points(:,4)==angle & ismember(existing,affected));
frame.points(unique([discard(:);replace(:)]),:) = [];
new = affected(current(affected)~=0);
[p,b] = ind2sub(size(current),new);
frame.points = [frame.points; p(:) b(:) full(reshape(current(new),[],1)) repmat(double(angle),numel(new),1)];
frame.raster = current;
frame.authored = angle;
end

function frame = coralIndexEdit(frame,action,k,U,angle)
% Reindex even points hidden by rotation. Erasing keeps the band slot.
if strcmp(action,'replace')
    frame = coralCapture(U,angle,[]);
    return
end
ids = frame.points(:,2);
switch action
    case 'insert'
        frame.points(ids>=k,2) = ids(ids>=k)+1;
        frame.raster = [frame.raster(:,1:k-1) sparse(size(frame.raster,1),1) frame.raster(:,k:end)];
        frame.raster = frame.raster(:,1:size(U,3));
    case 'delete'
        frame.points(ids>k,2) = ids(ids>k)-1;
        frame.points(ids==k,:) = [];
        if size(frame.raster,2)==1, frame.raster(:,1) = 0; else, frame.raster(:,k) = []; end
    case 'reverse'
        frame.points(:,2) = k+1-ids;
        frame.raster(:,1:k) = frame.raster(:,k:-1:1);
    case 'erase'
        frame.points(ids==k,:) = [];
        frame.raster(:,k) = 0;
    otherwise
        error('CoralCT:BandEdit','Unknown edit.')
end
frame.shape(3) = size(frame.raster,2);
assert(frame.shape(3)==size(U,3),'Inconsistent band indexing.')
end

function data = coralSaveFields(U,angle,frame)
% Existing readers need only userBands and x_ang, in matching coordinates.
% An unedited rotated preview must never overwrite the authored raster.
if isempty(frame)
    data.userBands = U;
    data.x_ang = angle;
    return
end
if frame.authored==angle
    data.userBands = U;
else
    data.userBands = coralRaster(frame,frame.authored);
end
data.x_ang = frame.authored;
if any(frame.points(:,4)~=frame.authored)
    data.coralClickSources = frame.points;
end
end

function extra = coralReadSources(path,layers)
% The optional metadata must be plain numeric data. Always allow old MATs.
extra = [];
info = whos('-file',path,'coralClickSources');
if isempty(info) || ~strcmp(info.class,'double') || info.sparse || info.complex || ...
        numel(info.size)~=2 || info.size(2)~=4, return, end
aux = load(path,'coralClickSources');
if all(aux.coralClickSources(:,3)<=layers)
    extra = aux.coralClickSources;
end
end

function slabDraw = coralViewSlab(X,angle,slab,thick,proj)
% Project a CT slab in the selected absolute view, sampling the original X.
% Positive rotation follows imrotate3(X,angle,[0 0 1],'linear','crop',...).
% slab is the center column, thick is the half-width, both in voxels.
[m,n,nz] = size(X);
lo = slab-thick;
hi = slab+thick;
if lo<1 || hi>n || hi<lo || lo~=fix(lo) || hi~=fix(hi)
    error('CoralCT:InvalidSlab','Invalid CT slab bounds.')
end
if angle==0
    sample = X(:,lo:hi,:);
else
    % Rotate only the source-coordinate planes to obtain the exact
    % inverse sampling coordinates, including imrotate3's edge decisions.
    [r,c] = ndgrid(1:m,1:n);
    % A cropped linear rotation can fill its last depth plane at some
    % fractional angles. Keep both coordinate maps on interior planes.
    rc = imrotate3(cat(3,r,r,c,c),double(angle),[0 0 1],'linear','crop','FillValues',0);
    r = rc(:,lo:hi,2);
    c = rc(:,lo:hi,3);
    blank = r==0;
    r(blank)=1;
    c(blank)=1;
    pixels = reshape(X,m*n,nz);
    if mod(angle,90)==0 && (mod(angle,180)==0 || mod(n-m,2)==0)
        sample = pixels(round(r(:))+m*(round(c(:))-1),:);
    else
        a = deg2rad(double(angle));
        R = [cos(a) -sin(a);sin(a) cos(a)];
        transform = affine3d(blkdiag(R,eye(2)));
        % Keep the same world origin as a full cropped rotation. Only request
        % output columns lo:hi so no second full CT volume is generated.
        center = [(n+1)/2 (m+1)/2];
        shift = center*R-center;
        crop = imref3d([m hi-lo+1 nz],[lo-.5 hi+.5]+shift(1), ...
            [.5 m+.5]+shift(2),[.5 nz+.5]);
        sample = imwarp(X,transform,'linear','OutputView',crop,'FillValues',-1000);
        % imwarp rounds its first/last sample positions near the edge
        % differently when given a smaller output region. Restore these
        % from the full field's original sampling coordinates.
        sample = reshape(sample,[],nz);
        edge = ~blank & (r<1.0000001 | c<1.0000001 | r>m-1e-7 | c>n-1e-7);
        if any(edge(:))
            r=r(edge(:));
            c=c(edge(:));
            r0=max(1,min(m-1,floor(r(:))));
            c0=max(1,min(n-1,floor(c(:))));
            i = r0+m*(c0-1);
            dr = r(:)-r0;
            dc = c(:)-c0;
            fixup = ((1-dr).*double(pixels(i,:))+dr.*double(pixels(i+1,:))).*(1-dc) + ...
                ((1-dr).*double(pixels(i+m,:))+dr.*double(pixels(i+m+1,:))).*dc;
            sample(edge(:),:) = cast(fixup,'like',X);
        end
    end
    sample(blank(:),:)=-1000;
    sample=reshape(sample,m,hi-lo+1,nz);
end
switch proj
    case 'mean'
        projected = mean(sample,2);
    case 'min'
        projected = min(sample,[],2);
    case 'max'
        projected = max(sample,[],2);
    otherwise
        error('CoralCT:InvalidProjection','Unknown CT projection.')
end
% Match the original preallocated double slabDraw, including singleton dims.
slabDraw = double(reshape(projected,m,nz).');
end

function slice = coralViewAxial(X,angle,k)
% Z-axis rotation never mixes adjacent depths. Repeat one plane because
% imrotate3 requires a 3D input. Preserve X class and row/column order.
slice = X(:,:,k);
if angle~=0
    pair = imrotate3(cat(3,slice,slice),double(angle),[0 0 1], ...
        'linear','crop','FillValues',-1000);
    slice = pair(:,:,1);
end
end

function [data,breaks,count,accepted] = editCoreBand(data,breaks,count,ct,action,k,choose)
% Break b skips the interval b -> b+1. A redo clears coordinates only.
% The insert argument k is the band ABOVE the new slot (0 inserts at top).
% Keep the map and all indices untouched until any ambiguity is resolved.
if nargin<7, choose = @questdlg; end
accepted = false;
n = coreBandExtent(data,ct,count);
first = double(~strcmp(action,'insert'));
if ~isnumeric(k) || ~isreal(k) || ~isscalar(k) || ~isfinite(k) || k~=fix(k) || k<first || k>n
    error('CoralCT:InvalidBand','Enter a whole band number from %d to %d.',first,n)
end
next = sort(double(breaks(:)'));
validateCoreBreaks(next,n);
switch action
    case 'insert'
        next(next>k) = next(next>k)+1;
        if any(next==k)
            message = sprintf(['A break separates bands %d and %d. Inserting new band %d moves the old lower band to %d.\n\n' ...
                'Before new band skips %d to %d. After new band skips %d to %d.'],k,k+1,k+1,k+2,k,k+1,k+1,k+2);
            reply = choose(message,'Place core break','Before new band','After new band','Cancel','Cancel');
            if strcmp(reply,'After new band')
                next(next==k) = k+1;
            elseif ~strcmp(reply,'Before new band')
                return
            end
        end
        if ct
            if k<n, data(:,:,k+2:n+1) = data(:,:,k+1:n); end
            data(:,:,k+1) = 0;
        else
            if k<n, data(:,k+2:n+1) = data(:,k+1:n); end
            data(:,k+1) = 0;
        end
        n = n+1;
    case 'delete'
        touched = next==k-1 | next==k;
        old = next(touched);
        next(touched) = [];
        next(next>k) = next(next>k)-1;
        if ~isempty(old)
            question = sprintf('Deleting band %d affects the break(s) after %s.',k,num2str(old));
            if k>1 && k<n
                message = sprintf(['%s\n\nKeep one break between old bands %d and %d ' ...
                    '(new bands %d and %d), or remove the affected break(s)?'],question,k-1,k+1,k-1,k);
                reply = choose(message,'Delete band','Keep one break','Remove breaks','Cancel','Cancel');
                if strcmp(reply,'Keep one break')
                    next = sort([next,k-1]);
                elseif ~strcmp(reply,'Remove breaks')
                    return
                end
            else
                message = sprintf('%s\n\nNo interval survives at this end. Delete the band and remove its break?',question);
                reply = choose(message,'Delete end band','Delete and remove','Cancel','Cancel');
                if ~strcmp(reply,'Delete and remove'), return, end
            end
        end
        if size(data,2+ct)==1
            data(:) = 0;
        elseif ct
            data(:,:,k) = [];
        else
            data(:,k) = [];
        end
        n = n-1;
    case 'erase'
        if ct, data(:,:,k) = 0; else, data(:,k) = 0; end
    case 'reverse'
        if ct, data(:,:,1:n) = data(:,:,n:-1:1); else, data(:,1:n) = data(:,n:-1:1); end
        next = sort(n-next);
    otherwise
        error('CoralCT:UnknownBandEdit','Unknown band edit.')
end
breaks = next;
count = n;
accepted = true;
end

function n = coreBandExtent(data,ct,count)
% Never renumber later slots just because an earlier band is being redrawn.
if ct, occupied = max(max(data,[],1),[],2); else, occupied = max(data,[],1); end
n = min(size(data,2+ct),max([0; count; find(occupied(:),1,'last')]));
end

function validateCoreBreaks(b,n)
if ~isnumeric(b) || ~isreal(b) || (~isempty(b) && ~isvector(b)) || ...
        any(~isfinite(b) | b~=fix(b) | b<1 | b>=n) || numel(unique(b))~=numel(b)
    error('CoralCT:InvalidBreaks',['Each break needs a unique whole band number with a band below it. ' ...
        'Check Edit core breaks. Enter none to clear all breaks.'])
end
end

function b = parseCoreBreaks(value)
s = strtrim(char(value));
if strcmpi(s,'none'), b = []; return, end
if isempty(regexp(s,'^\d+(?:(?:\s*[,;]\s*|\s+)\d+)*$','once'))
    error('CoralCT:InvalidBreakList','Enter band numbers separated by spaces or commas, or enter none to clear all breaks.')
end
b = sort(str2double(regexp(s,'\d+','match')));
if any(b<1 | ~isfinite(b)) || numel(unique(b))~=numel(b)
    error('CoralCT:InvalidBreakList','Enter distinct positive whole band numbers.')
end
end

function [b,n,ok] = breaksForTextEdit(previous,replacement,b,ct,ask)
% A coordinate table specifies no old-to-new identity mapping. Do not infer
% break positions if either endpoint changes or the band list is renumbered.
if nargin<5, ask = @inputdlg; end
ok = true;
n = coreBandExtent(replacement,ct,0);
if isempty(b) || isequal(previous,replacement), return, end
oldN = coreBandExtent(previous,ct,0);
needsReview = oldN~=n || any(b>=n | b<1 | b~=fix(b) | ~isfinite(b));
if ~needsReview
    ends = unique([b(:); b(:)+1]);
    if ct
        needsReview = ~isequal(previous(:,:,ends),replacement(:,:,ends));
    else
        needsReview = ~isequal(previous(:,ends),replacement(:,ends));
    end
end
if ~needsReview, return, end
prompt = sprintf(['Band positions or numbering changed (%d to %d bands). Previous breaks followed %s.\n' ...
    'Enter ALL band numbers above breaks in the new map. Enter none to remove all.\n' ...
    'Cancel leaves the map and breaks unchanged.'],oldN,n,num2str(b(:)'));
answer = ask({prompt},'Review core breaks',[1 76],{''});
if isempty(answer), ok = false; return, end
candidate = parseCoreBreaks(answer{1});
validateCoreBreaks(candidate,n)
if ct, active = max(max(replacement,[],1),[],2); else, active = max(replacement,[],1); end
if any(~active(candidate) | ~active(candidate+1))
    error('CoralCT:EmptyBreakEndpoint','Each break must have a defined band on both sides.')
end
b = candidate;
end

function issues = coralBandQC(userBands,breaksBands,g,limits)
%CORALBANDQC Screen a raw CoralCT map in its current display orientation.
% Z is depth from the top, BEFORE the processor changes z to layers-z.
% Distances are lateral mm to the nearest STORED point (including any
% +/-1-slice replicas). They do not measure CT contrast or tracing accuracy.
% Each CT surface is evaluated on its integer voxel footprint, without
% extrapolation or smoothing. Keep only two neighboring surfaces in memory.
issues = struct('block',{},'band',{},'other',{},'kind',{},'message',{},'r',{},'c',{});
if ~isnumeric(userBands) || ~isreal(userBands) || ...
        ~isscalar(g.ct) || ~ismember(g.ct,[0 1]) || ...
        any(~isfinite([g.dx g.dz g.rows g.cols g.layers])) || ...
        any([g.dx g.dz g.rows g.cols g.layers]<=0) || ...
        (g.ct && (ndims(userBands)>3 || ~isequal([size(userBands,1) size(userBands,2)],[g.rows g.cols]))) || ...
        (~g.ct && (~ismatrix(userBands) || size(userBands,1)~=g.cols))
    flag(true,0,0,'Geometry','Check map dimensions and pixel spacing against the scan.',0,0)
    return
end
if g.ct
    shape = [g.rows g.cols];
else
    shape = [1 g.cols];
end
% Reshaping does not copy the data. Trailing blank slots are normal.
planes = reshape(userBands,prod(shape),[]);
used = any(planes,1);
last = find(used,1,'last');
if isempty(last) || last < 2
    flag(true,0,0,'Too few bands','At least two bands are needed for an interval.',0,0)
    return
end
skipped = false(1,last-1);
if ~isnumeric(breaksBands) || ~isreal(breaksBands) || ...
        (~isempty(breaksBands) && ~isvector(breaksBands)) || ...
        any(~isfinite(breaksBands(:)) | breaksBands(:)~=fix(breaksBands(:)) | ...
            breaksBands(:)<1 | breaksBands(:)>=last) || numel(unique(breaksBands))~=numel(breaksBands)
    flag(true,0,0,'Breaks',sprintf('Use distinct break indices from 1 to %d. A break skips the interval below that band.',last-1),0,0)
    return
end
skipped(breaksBands) = true;
if all(skipped)
    flag(true,0,0,'Breaks','All intervals are skipped. Leave at least one interval for processing.',0,0)
end
spacing = nan(1,last-1);
positions = zeros(last-1,2);
current = [];
for n=1:last
    prev = current;
    current = [];
    if ~used(n)
        flag(true,n,0,'Missing',sprintf('Band %d is empty before the last defined band.',n),0,0)
        continue
    end
    [id,~,z] = find(planes(:,n));
    id = id(:);
    z = double(z(:));
    bad = find(~isfinite(z) | z<1 | z~=fix(z) | z>g.layers,1);
    if ~isempty(bad)
        [r,c] = ind2sub(shape,id(bad));
        flag(true,n,0,'Depth',sprintf('Band %d has a depth outside valid integer layers 1 to %d.',n,g.layers),r,c)
        continue
    end
    % The current processor uses zero as its empty marker after the flip.
    edge = z==g.layers;
    if any(edge)
        [r,c] = ind2sub(shape,id(find(edge,1)));
        flag(all(edge),n,0,'Last layer',sprintf('Band %d has %d points at the last layer. Processing discards these points.',n,nnz(edge)),r,c)
        id(edge) = []; z(edge) = [];
        if isempty(id), continue, end
    end
    [rr,cc] = ind2sub(shape,id);
    if numel(id)<2
        flag(true,n,0,'Support',sprintf('Band %d has only one usable point. Add points across the band.',n),rr(1),cc(1))
        continue
    end
    rows = min(rr):max(rr);
    cols = min(cc):max(cc);
    if g.ct
        % A standard single slab occupies three columns. Do not require
        % multiple views or a minimum fraction of the cross-section.
        if rank([rr-rr(1) cc-cc(1)])<2
            flag(true,n,0,'Support',sprintf('Band %d has collinear points. CT interpolation needs noncollinear points, even on one slab.',n),rr(1),cc(1))
            continue
        end
        F = scatteredInterpolant(rr,cc,z,'linear','none');
        surface = F({rows,cols});
    else
        surface = interp1(cc,z,cols,'linear');
    end
    covered = isfinite(surface);
    % Use a cropped footprint for the distance transform. All clicked
    % voxels lie inside this same box, so cropping cannot change distances.
    clicks = false(size(surface));
    clicks(sub2ind(size(clicks),rr-rows(1)+1,cc-cols(1)+1)) = true;
    d = double(bwdist(clicks))*g.dx;
    d(~covered) = 0;
    [far,k] = max(d(:));
    weak = nnz(d>limits.nearMM)/nnz(covered);
    if weak>0.5 || far>limits.farMM
        [ri,ci] = ind2sub(size(d),k);
        flag(false,n,0,'Support',sprintf('Band %d has %.1f%% of its footprint farther than %.2g mm from a stored point. Maximum distance is %.2f mm.',n,100*weak,limits.nearMM,far),rows(ri),cols(ci))
    end
    current = nan(shape);
    current(rows,cols) = surface;
    if isempty(prev) || skipped(n-1), continue, end
    a = n-1;
    maskA = isfinite(prev);
    maskB = isfinite(current);
    shared = find(maskA & maskB);
    if isempty(shared)
        flag(false,a,n,'Overlap',sprintf('Bands %d and %d have no shared footprint. Check coverage or a missing break.',a,n),rr(1),cc(1))
        continue
    end
    overlap = 100*numel(shared)/min(nnz(maskA),nnz(maskB));
    [r,c] = ind2sub(shape,shared(ceil(end/2)));
    if overlap<limits.overlapPct
        flag(false,a,n,'Overlap',sprintf('Bands %d and %d overlap on %.1f%% of the smaller footprint.',a,n,overlap),r,c)
    end
    delta = current(shared)-prev(shared);
    % Ignore floating-point noise on an exact touch.
    delta(abs(delta)<1e-8) = 0;
    if any(delta<=0)
        [~,k] = min(delta);
        [rb,cb] = ind2sub(shape,shared(k));
        % Only block when no positive interval can exist anywhere, or
        % the two traces are identical over both complete footprints.
        reversed = max(z)<=min(prev(maskA));
        identical = all(delta==0) && isequal(maskA,maskB);
        if reversed || identical
            flag(true,a,n,'Order',sprintf('Bands %d and %d coincide or are reversed. Check numbering and breaks.',a,n),rb,cb)
        else
            flag(false,a,n,'Crossing',sprintf('Bands %d and %d touch or reverse on %.1f%% of the shared footprint. Check the traces.',a,n,100*nnz(delta<=0)/numel(delta)),rb,cb)
        end
    end
    med = median(delta);
    if med>0 && overlap>=limits.overlapPct
        spacing(a) = med*g.dz;
        [~,k] = min(abs(delta-med));
        [positions(a,1),positions(a,2)] = ind2sub(shape,shared(k));
    end
end
if nnz(isfinite(spacing))>=3
    typical = median(spacing(isfinite(spacing)));
    for a=find(spacing<limits.lowRatio*typical | spacing>limits.highRatio*typical)
        flag(false,a,a+1,'Spacing',sprintf('Bands %d and %d have median vertical spacing %.2f mm vs %.2f mm typical. This is a proxy for extension.',a,a+1,spacing(a),typical),positions(a,1),positions(a,2))
    end
end

    function flag(block,first,second,kind,message,r0,c0)
        if ~g.ct, r0=0; end
        issues(end+1) = struct('block',logical(block),'band',first,'other',second,...
            'kind',kind,'message',message,'r',r0,'c',c0);
    end
end

function limits = coralQCLimits()
% Session-level screening thresholds in physical units. They are neither
% taxon-specific estimates nor probabilities of correct band identification.
limits = struct('nearMM',3,'farMM',5,'overlapPct',20,'lowRatio',.35,'highRatio',2.5);
end

function [limits,changed] = coralSetLimits(limits)
changed = false;
names = {'nearMM','farMM','overlapPct','lowRatio','highRatio'};
prompts = {'Green through this distance (mm)', ...
    'Amber through this distance (mm), red beyond', ...
    'Warn below this overlap (% of smaller footprint)', ...
    'Low spacing threshold (multiple of median)', ...
    'High spacing threshold (multiple of median)'};
entry = cellfun(@(key) num2str(limits.(key)),names,'UniformOutput',false);
while true
    entry = inputdlg(prompts,'Band checks and interpolation support',[1 64],entry);
    if isempty(entry), return, end
    v = str2double(entry);
    if isreal(v) && all(isfinite(v)) && v(1)>=0 && v(2)>v(1) && ...
            v(3)>=0 && v(3)<=100 && v(4)>0 && v(4)<1 && v(5)>1
        for k=1:numel(names), limits.(names{k}) = v(k); end
        changed = true;
        return
    end
    uiwait(errordlg(['Use increasing nonnegative distances, overlap from 0 to 100, ' ...
        'a low ratio between 0 and 1 and a high ratio greater than 1.'],'Check thresholds','modal'))
end
end

function [colored,dots] = coralSupportData(clicks,g,slab,traces,limits)
% Column 1 is physical x, column 2 is display y, column 3 is band number.
% Color by distance within the transverse plane to the same band's nearest
% stored sample. X-rays use horizontal distance. Never bridge a missing span.
if ~g.ct, slab = 1; end
colors = cell(size(clicks,2),3);
markers = cell(size(clicks,2),1);
for id = 1:size(clicks,2)
    [loc,~,depth] = find(clicks(:,id));
    if isempty(loc), continue, end
    if g.ct
        [r,c] = ind2sub([g.rows g.cols],loc);
        onPlane = c==slab;
        markers{id} = [r(onPlane)*g.dx (g.layers-depth(onPlane))*g.dz];
    else
        r = loc;
        c = ones(size(loc));
        markers{id} = [r*g.dx depth*g.dz];
    end
    xy = traces(traces(:,3)==id,1:2);
    if size(xy,1)<2, continue, end
    if ~g.ct
        xi = (round(min(xy(:,1))/g.dx):round(max(xy(:,1))/g.dx))';
        xy = [xi*g.dx interp1(xy(:,1),xy(:,2),xi*g.dx,'linear')];
    end
    xi = round(xy(:,1)/g.dx);
    base = min([r;xi])-1;
    left = min([c;slab])-1;
    mask = false(max([r;xi])-base,max([c;slab])-left);
    mask(sub2ind(size(mask),r-base,c-left)) = true;
    distances = bwdist(mask);
    d = double(distances(xi-base,slab-left))*g.dx;
    dist = max(d(1:end-1),d(2:end));
    level = 1+(dist>limits.nearMM)+(dist>limits.farMM);
    level(any(~isfinite(xy(1:end-1,:)),2) | any(~isfinite(xy(2:end,:)),2) | diff(xi)>1) = 0;
    for k=1:3
        % Keep same-color runs together to retain B's dashed style.
        edges = diff([false;level==k;false]);
        starts = find(edges==1);
        stops = find(edges==-1);
        lines = cell(numel(starts),1);
        for j=1:numel(starts)
            lines{j} = [xy(starts(j):stops(j),:);NaN NaN];
        end
        colors{id,k} = vertcat(lines{:});
    end
end
colored = cell(1,3);
for k=1:3, colored{k} = vertcat(colors{:,k}); end
dots = vertcat(markers{:});
end

function coralPlotSupport(ax,clicks,g,slab,traces,limits,style,tag)
[segments,dots] = coralSupportData(clicks,g,slab,traces,limits);
palette = [.18 1 .55;1 .79 .12;1 .27 .30];
props = {'Tag',tag,'Clipping','on','HitTest','off','PickableParts','none'};
for k=1:3
    data = segments{k};
    if isempty(data), continue, end
    line(ax,data(:,1),data(:,2),'Color',palette(k,:),'LineWidth',1.4,'LineStyle',style,props{:});
end
if ~isempty(dots)
    line(ax,dots(:,1),dots(:,2),'Color','w','LineStyle','none','Marker','.', ...
        'MarkerSize',7,props{:});
end
end

function traces = coralDisplayTraces(U,drawn,g,slab)
% Use the actual editing display, including the selected smoothing mode.
count = size(U,2+g.ct);
parts = cell(count,1);
for id=1:min(count,size(drawn,2+g.ct))
    if g.ct
        depth = double(drawn(:,slab,id));
        xi = find(depth>0 & isfinite(depth));
        if numel(xi)<2, continue, end
        xi = (xi(1):xi(end))';
        y = g.layers-depth(xi);
        y(depth(xi)==0) = NaN;
    else
        depth = drawn(:,id);
        xi = find(depth>0 & isfinite(depth));
        if numel(xi)<2, continue, end
        y = depth(xi);
    end
    parts{id} = [xi*g.dx double(y)*g.dz repmat(id,numel(xi),1)];
end
traces = [zeros(0,3);vertcat(parts{:})];
end

function [proceed,focus] = coralReviewIssues(issues,processing,limits,ct)
% Modal inspection occurs before saving, opening a connection or processing.
proceed = false;
focus = [];
if processing && isempty(issues)
    proceed = true;
    return
end
blocks = [issues.block];
issues = issues([find(blocks) find(~blocks)]);
w = 775; h = 485;
dlg = dialog('Name','CoralCT   |   Check bands','Units','pixels', ...
    'Position',[100 100 w h],'Resize','off','Visible','off','Color',[.96 .97 .98], ...
    'CloseRequestFcn',@cancel,'Tag','CoralQCReport');
movegui(dlg,'center')
headline = sprintf('%d blocking issues     %d warnings',nnz(blocks),nnz(~blocks));
if isempty(issues), headline = 'No issues found by these checks'; end
if any(blocks)
    explanation = 'Correct the blocking issues before processing. Select a row for details.';
elseif ~isempty(issues)
    explanation = 'Warnings can reflect real growth or sparse sampling. Review the image or continue.';
else
    explanation = 'Review the top year, band continuity and core breaks before interpreting the result.';
end
label([20 438 735 32],headline,15,'bold');
label([20 407 735 25],explanation,11,'normal');
rows = cell(max(1,numel(issues)),1);
if isempty(issues), rows{1} = 'No flagged bands.'; end
for k=1:numel(issues)
    issue = issues(k);
    if issue.block, level = 'BLOCK'; else, level = 'WARN'; end
    rows{k} = sprintf('%s    %s    %s',level,issue.kind,issue.message);
end
list = coralUi(@uicontrol,1,13,dlg,'Style','listbox','Position',[20 226 735 177], ...
    'String',rows,'Value',1,'FontSize',11,'BackgroundColor','w', ...
    'Tag','CoralQCList','Callback',@select);
details = label([20 163 735 58],'',11,'bold');
if ct, plane = 'Checked at 0 degrees. Show on scan returns to this orientation.';
else, plane = 'Checked in the original X-ray plane.'; end
label([20 67 735 86],sprintf(['%s\n' ...
    'Warn if more than half the band area is over %.3g mm from a stored point OR any part is over %.3g mm away.\n' ...
    'Overlap below %.3g%% and spacing outside %.3g to %.3g times the median are flagged. Skipped intervals are excluded.'], ...
    plane,limits.nearMM,limits.farMM,limits.overlapPct,limits.lowRatio,limits.highRatio),10,'normal');
jump = coralUi(@uicontrol,1,14,dlg,'Style','pushbutton','Position',[20 17 175 37], ...
    'String','Show on scan','Callback',@showBand,'Enable','off','Tag','CoralQCShow');
coralUi(@uicontrol,1,14,dlg,'Style','pushbutton','Position',[385 17 175 37], ...
    'String','Return to editing','Callback',@cancel,'Tag','CoralQCReturn');
if processing && ~any(blocks)
    coralUi(@uicontrol,1,14,dlg,'Style','pushbutton','Position',[575 17 180 37], ...
        'String','Continue processing','BackgroundColor',[.65 .89 .74], ...
        'Callback',@approve,'Tag','CoralQCContinue');
end
select()
set(dlg,'Visible','on')
uiwait(dlg)
if isgraphics(dlg), delete(dlg), end
    function out = label(position,value,sz,weight)
        out = coralUi(@uicontrol,1,sz+2,dlg,'Style','text','HorizontalAlignment','left', ...
            'Position',position,'String',value,'BackgroundColor',dlg.Color, ...
            'ForegroundColor',[.05 .18 .24],'FontName','Arial','FontSize',sz,'FontWeight',weight);
    end
    function select(varargin)
        if isempty(issues), return, end
        picked = issues(list.Value);
        details.String = picked.message;
        if picked.band>0
            jump.Enable = 'on';
        else
            jump.Enable = 'off';
        end
    end
    function showBand(varargin)
        if isempty(issues), return, end
        focus = issues(list.Value);
        uiresume(dlg)
    end
    function approve(varargin)
        proceed = processing && ~any(blocks);
        uiresume(dlg)
    end
    function cancel(varargin)
        uiresume(dlg)
    end
end

function stats = coralGetZip(server,folder,report)
% The authorized sample directory is already open on this SFTP connection.
if ~isfolder(folder), mkdir(folder); end
finalPath = fullfile(folder,'dicoms.zip');
if isfolder(finalPath), error('CoralCT:ZipDestination','A folder occupies the ZIP destination.'), end
stage = tempname(folder);
mkdir(stage)
clean = onCleanup(@()coralRemoveStage(stage));
candidate = fullfile(stage,'dicoms.zip');
expected = NaN;
try
    listing = dir(server);
    item = listing(strcmp({listing.name},'dicoms.zip'));
    if isscalar(item) && item.bytes>0, expected = double(item.bytes); end
catch
    % Some servers allow SFTP reads but do not support directory listings.
end
stats = struct('bytes',0,'seconds',NaN,'source','','note','', ...
    'unzip',NaN,'decode',NaN,'elapsed',NaN,'ready',false);
report('Downloading sample ZIP over SFTP...')
start = tic;
mget(server,'dicoms.zip',stage);
stats.seconds = toc(start);
stats.bytes = coralVerifyZip(candidate,expected);
stats.source = 'SFTP';
% Replace a local archive only after checking the new one.
[ok,reason] = movefile(candidate,finalPath,'f');
if ~ok, error('CoralCT:ZipDestination','Cannot save the downloaded ZIP. %s',reason), end
stats.ready = true;
end

function bytes = coralVerifyZip(file,expected)
info = dir(file);
if ~isscalar(info) || info.bytes==0 || (isfinite(expected) && double(info.bytes)~=expected)
    error('CoralCT:IncompleteZip','Incomplete scan download.')
end
bytes = double(info.bytes);
try
    archive = java.util.zip.ZipFile(file);
    finish = onCleanup(@()archive.close());
    if archive.size()==0, error('CoralCT:BadZip','Empty ZIP.'), end
catch
    error('CoralCT:BadZip','The downloaded file has no readable ZIP directory.')
end
end

function coralRemoveStage(stage)
if isfolder(stage)
    try
        rmdir(stage,'s')
    catch
        warning('CoralCT:Cleanup','Unable to remove the temporary transfer directory.')
    end
end
end

function coralCheckScanZip(file)
% Use the same ZIP directory check as the viewer before making a new core.
try
    coralVerifyZip(file,NaN);
catch
    error('CoralCT:Upload','Choose a readable, nonempty scan ZIP.')
end
end

function coralSendScanZip(net,folder,source,notify)
% The existing submission flow has authorized and opened this directory.
% Publish only a complete ZIP. No transport retries after a rename attempt.
[~,stem,ext]=fileparts(source);
leaf=[stem ext];coralLeaf(leaf)
info=dir(source);
assert(isscalar(info) && info.bytes>0 && strcmpi(ext,'.zip'),'CoralCT:Upload','Choose a nonempty scan ZIP.')
here=regexprep(char(cd(net)),'^/+|/+$','');
assert(strcmp(here,folder),'CoralCT:Upload','Unexpected upload directory. Reconnect and try again.')
coralCheckDestination(net,leaf)
coralPublish({net},{source},true,[],[],notify)
entries=dir(net);
assert(~isempty(entries),'CoralCT:Upload','Could not confirm the scan on CoralCache.')
sent=entries(strcmp({entries.name},leaf));
assert(isscalar(sent) && sent.bytes==info.bytes,'CoralCT:Upload','Check scan size on CoralCache before retrying.')
end

function coralCheckDestination(net,leaf)
entries=dir(net);
assert(isempty(entries) || ~any(strcmpi({entries.name},leaf)), ...
    'CoralCT:Conflict','Scan already exists. No replacement made.')
end

function coralScanProgress(label,text)
if ~isgraphics(label),return,end
try
    set(label,'String',text,'Visible','on')
    drawnow nocallbacks
catch
    % A closed status label must not cause an upload to be repeated.
end
end

function message = coralZipSummary(stats)
if strcmp(stats.source,'Local')
    lines = {sprintf('Local DICOMs reused in %.2f s. No ZIP transfer.',stats.copy)};
else
    lines = {sprintf('Scan archive     %.2f MB',stats.bytes/1e6)};
    if ~isempty(stats.note), lines{end+1} = [stats.note ' Used SFTP.']; end
    lines{end+1} = sprintf('%s     %.2f s     %.2f MB/s', ...
        stats.source,stats.seconds,stats.bytes/1e6/max(stats.seconds,eps));
    if isfinite(stats.unzip), lines{end+1} = sprintf('ZIP extraction     %.2f s',stats.unzip); end
end
lines{end+1} = sprintf('DICOM loading     %.2f s',stats.decode);
lines{end+1} = sprintf('Total before display     %.2f s',stats.elapsed);
message = strjoin(lines,newline);
end

function result = coralTransferDialog(titleText,heading,rows,choices,widths)
result = '';
w = 540;
h = 108+22*numel(rows);
paper = [0.98 0.985 0.99];
d = dialog('Name',titleText,'Units','pixels','Position',[60 60 w h], ...
    'Visible','off','Tag','CoralTransferDialog','Color',paper,'CloseRequestFcn',@cancel);
keep = onCleanup(@()closePanel(d));
coralUi(@uicontrol,1,18,d,'Style','text','Position',[24 h-44 w-48 27], ...
    'BackgroundColor',paper,'HorizontalAlignment','left','FontSize',15, ...
    'FontWeight','bold','ForegroundColor',[0.04 0.28 0.35],'String',heading);
for k=1:numel(rows)
    coralUi(@uicontrol,1,13,d,'Style','text','Position',[24 h-47-22*k w-48 22], ...
        'HorizontalAlignment','left','BackgroundColor',paper,'FontSize',12, ...
        'String',rows{k});
end
x = w-23-sum(widths)-10*(numel(choices)-1);
for k=1:numel(choices)
    coralUi(@uicontrol,1,14,d,'Style','pushbutton','Position',[x 14 widths(k) 32], ...
        'String',choices{k},'Callback',@choose,'FontSize',12);
    x = x+widths(k)+10;
end
movegui(d,'center')
set(d,'Visible','on')
uiwait(d)
closePanel(d)
    function choose(src,~)
        if ~strcmp(src.String,'Cancel'), result = src.String; end
        uiresume(d)
    end
    function cancel(~,~)
        uiresume(d)
    end
    function closePanel(fig)
        if isgraphics(fig), delete(fig), end
    end
end

function ticks = coralDegreeTicks(scale)
% Only the printed scale is sparse in compact windows. Resolution is 1 degree.
ticks = 0:15:180;
if coralModernType() && scale<1.12
    ticks = 0:30:180;
end
end

function score = coralConfidenceEntry(panel,control,scale,captionColor)
% The existing control holds the exported value. The catalog excludes the
% legacy 0.001 sentinel from averages, so leave the field blank until rated.
dial = isprop(control,'ValueChangedFcn');
left = 705;
if ~dial, left = 823; end
caption = coralUi(@uilabel,scale,14,panel,'Text','Enter score','HorizontalAlignment','center', ...
    'Position',scale*[left 679 108 25],'FontColor',captionColor);
score = coralUi(@uieditfield,scale,15,panel,'Placeholder','Unrated', ...
    'Position',scale*[left 647 108 30],'HorizontalAlignment','center', ...
    'Tooltip','Enter 0 to 10 or clear for unrated. CoralCT reserves 0.001 for unrated maps.', ...
    'Tag','CoralConfidenceScore','ValueChangedFcn',@readScore);
originalColor = score.BackgroundColor;
displayScore(control.Value)
if dial
    control.ValueChangingFcn = @(~,event) displayScore(event.Value);
    control.ValueChangedFcn = @(s,~) displayScore(s.Value);
else
    control.Callback = @(s,~) displayScore(s.Value);
end
    function displayScore(value)
        score.UserData = true;
        caption.Text = 'Enter score';
        score.BackgroundColor = originalColor;
        if value==0.001, score.Value=''; else, score.Value=sprintf('%.8g',value); end
    end
    function readScore(~,~)
        entry = strrep(strtrim(score.Value),',','.');
        if isempty(entry), entry = '0.001'; end
        value = str2double(entry);
        if ~isreal(value) || ~isfinite(value) || value<0 || value>10
            score.UserData = false;
            caption.Text = 'Use 0 to 10';
            score.BackgroundColor = [1 .80 .72];
            return
        end
        control.Value = value;
        displayScore(value)
    end
end

function coralFillQCView(ax,surface,slabImage,dx,dz)
% Check bands initially draws a short crop across the full scan width.
% Equal scaling can expose more rows. Fill only the visible part of the
% already projected slice. Leave the camera, overlay and saved points alone.
if ~isgraphics(ax) || ~isgraphics(surface,'surface') || isempty(slabImage), return, end
bounds = get(ax,'YLim') ./ dz;
first = max(1,floor(bounds(1)));
last = min(size(slabImage,1),ceil(bounds(2)));
if first>=last, return, end
old = get(surface,'YData');
if isempty(old) || (old(1)<=first*dz && old(end)>=last*dz), return, end
visible = slabImage(first:last,:);
set(surface,'XData',(1:size(visible,2))*dx,'YData',(first:last)*dz, ...
    'ZData',zeros(size(visible)),'CData',visible)
end

function sizePx = coralWinSize(original,designPx,scale)
% Dynamic sizes must use the same units as the corresponding control.
sizePx = original;
if ispc && coralModernType()
    sizePx = max(9,round(designPx*scale));
end
end

function h = coralLoadingMovie(parent,root,kind,index,scale)
% Each local page plays a silent WebM loop and supplies its own still image.
% The core-opening pages use numbered HTML files with descriptive clip names.
small = min(1,scale);
switch kind
    case 'core'
        clips = {'removingcore','removingcore2','coring1','coring2','coring3'};
        page = sprintf('core_movie%d',index);
        clip = clips{index};
        % Align the movie with the fixed-width progress bar. Leave space for credits.
        pos = [200*scale+250*(1-small),250*scale,small*[500 500]];
    case 'submit'
        page = sprintf('ct_movie%d',index);
        clip = page;
        pos = [80*scale,36*scale,small*[450 630]];
    case 'analysis'
        page = 'analysis_movie';
        clip = page;
        bottom = 30 + 70*(index==1); % The CT progress bar needs extra room.
        pos = [200*scale,bottom*scale,small*[700 700]];
end
base = fullfile(root,'loading_movies');
% The reversible source update keeps the original movie folder intact.
% Compiled builds package only the selected players in loading_movies.
if ~isdeployed && isfolder(fullfile(base,'CoralCT313'))
    base=fullfile(base,'CoralCT313');
end
html = fullfile(base,[page '.html']);
poster = fullfile(base,[clip '.jpg']);
% If only an earlier media directory is available, keep its original player.
if isfile(html) && (isfile(fullfile(base,[clip '.webm'])) || ~isfile(poster))
    try
        h = uihtml(parent,'Position',pos,'HTMLSource',html);
        return
    catch
        % A missing HTML renderer must not interrupt a scan or an export.
    end
end
if isfile(poster)
    try
        h = uiimage(parent,'Position',pos,'ImageSource',poster,'ScaleMethod','fit');
        return
    catch
        % A damaged still is cosmetic too. Keep the usual hide/delete behavior.
    end
end
h = uilabel(parent,'Position',pos,'Text','');
end

function h = coralUi(create,scale,spec,parent,varargin)
% The first number is Arial pixel size at the original 1112 x 800 layout.
% An optional rectangle uses the same design units. Apply display scale once.
% Leave plots, observer coordinates, saved maps and native icon buttons alone.
if coralModernType()
    fs = max(8+double(ispc),round(spec(1)*scale));
    keys = varargin(1:2:end);
    if numel(spec)==5
        where = find(strcmpi(keys,'Position'),1);
        varargin{2*where} = scale*spec(2:5);
    end
    % Supply the unit before the size. Remove duplicates from the old call.
    drop = find(strcmpi(keys,'FontSize') | strcmpi(keys,'FontName'));
    if ~isempty(drop)
        varargin([2*drop-1,2*drop]) = [];
    end
    if isequal(create,@uicontrol)
        varargin(end+1:end+2) = {'FontUnits','pixels'};
    end
    varargin(end+1:end+4) = {'FontName','Arial','FontSize',fs};
end
h = create(parent,varargin{:});
end

function active = coralModernType()
persistent enabled
if isempty(enabled)
    enabled = (ismac || ispc) && ~isMATLABReleaseOlderThan('R2025a');
end
active = enabled;
end

function value = coralModernLayout(oldValue,modernValue)
value = oldValue;
if coralModernType(), value = modernValue; end
end

function coralLastScanCaption(button,name,scale)
% Allow long core/section identifiers without making the whole menu smaller.
if ~coralModernType(), return, end
name = char(name);
shown = ['(' name ')'];
font = 16;
caption = {'Open last scan';shown};
if numel(shown)>18
    font = 13;
    if numel(shown)>23
        cut = floor(numel(shown)/2);
        if numel(shown)>44
            shown = [shown(1:19) '...' shown(end-19:end)];
            cut = 21;
        end
        caption = {'Open last scan';shown(1:cut);shown(cut+1:end)};
    end
end
set(button,'String',caption,'TooltipString',name,'FontSize',max(8+double(ispc),round(font*scale)))
end

function unequal = coralUnequalSpacing(horizontalMM,verticalMM)
% Ignore floating-point roundoff in differences of slice positions.
unequal = abs(verticalMM-horizontalMM) > 1e-9*max(horizontalMM,verticalMM);
end
function coralSafeMap(filePath,savedMap)
% Store the standard fields, alongside a recoverable last good commit.
if ~endsWith(filePath,'.mat','IgnoreCase',true), filePath=[filePath '.mat']; end
parent=fileparts(filePath);
draft=[tempname(parent) '.mat'];
cleanup=onCleanup(@()coralRemoveDraft(draft));
save(draft,'-struct','savedMap')
info=whos('-file',draft);
k=find(strcmp({info.name},'userBands'));
assert(isscalar(k) && isequal(size(savedMap.userBands),info(k).size) && ...
    strcmp(class(savedMap.userBands),info(k).class) && ...
    isequal(sort(fieldnames(savedMap)),sort({info.name}')),'CoralCT:Checkpoint','Incomplete map. The previous file is unchanged.')
if isfile(filePath)
    % Ignore the dated description in an otherwise identical MAT v5 file.
    previousInfo=dir(filePath); draftInfo=dir(draft);
    if previousInfo.bytes==draftInfo.bytes && draftInfo.bytes>128
        priorBytes=coralFileBytes(filePath); nextBytes=coralFileBytes(draft);
        if isequal(priorBytes(117:end),nextBytes(117:end)), return, end
    end
    [~,stem]=fileparts(filePath);
    backup=fullfile(parent,[stem '.previous']);
    tmp=[tempname(parent) '.bak'];
    release=onCleanup(@()coralRemoveDraft(tmp));
    [ok,msg]=copyfile(filePath,tmp);
    if ~ok, error('CoralCT:Backup','%s',msg), end
    [ok,msg]=movefile(tmp,backup,'f');
    if ~ok, error('CoralCT:Backup','%s',msg), end
end
[ok,msg]=movefile(draft,filePath,'f');
if ~ok, error('CoralCT:Checkpoint','Cannot commit the map. %s',msg), end
end

function coralRemoveDraft(p)
try
    if isfile(p), delete(p); elseif isfolder(p), rmdir(p,'s'); end
catch
    warning('CoralCT:Cleanup','Could not clean up temporary storage.')
end
end

function b=coralFileBytes(p)
f=fopen(p,'rb');
assert(f>=0,'CoralCT:LocalFile','Cannot read the requested file.')
done=onCleanup(@()fclose(f));
b=fread(f,Inf,'*uint8');
fileInfo=dir(p);
assert(isscalar(fileInfo) && fileInfo.bytes==numel(b),'CoralCT:LocalFile','Could not read an entire file.')
end

function coralCheckFile(net,remote,local)
folder=tempname; mkdir(folder);
done=onCleanup(@()coralRemoveDraft(folder));
mget(net,remote,folder);
assert(coralEqualMaps(fullfile(folder,remote),local),...
    'CoralCT:Conflict','Remote file differs from the expected copy. Refresh before retrying.')
end

function coralLeaf(n)
assert(ischar(n) && isrow(n) && ~isempty(strtrim(n)) && ~ismember(string(n),[".",".."]) && ...
   ~any(ismember(n,['/*?[]' char(92) char(0:31)])),'CoralCT:Name','Invalid file or folder name.')
end

function coralCloseRemote(c)
try close(c); catch, end
end

function coralPutVerified(net,file,requireNew,varargin)
coralPublish({net},{file},requireNew,varargin{:});
end

function coralSubmissionMessage(label,message)
% A status display must not interrupt an upload or its rollback.
if ~isgraphics(label), return, end
try
    set(label,'String',{message;'Please keep CoralCT open.'},'Visible','on')
    drawnow nocallbacks
catch
    % An unavailable display must not trigger a second submission.
end
end

function coralPublish(nets,files,onlyNew,original,history,reportStatus)
if nargin<6, reportStatus=[]; end
% Ordered swaps. Prepare and byte-check every transfer before using its final name.
% 'original' points at the exact snapshot read before a shared edit.
n=numel(files);
if nargin<4 || isempty(original), original=cell(1,n); end
if nargin<5 || isempty(history), history=cell(1,n); end
if isscalar(onlyNew), onlyNew=repmat(onlyNew,1,n); end
work=tempname;mkdir(work);
clean=onCleanup(@()coralRemoveDraft(work));
swapping=zeros(1,n); uploaded=false(1,n); moved=false(1,n); committed=false(1,n);
names=cell(1,n); stage=names; prior=names;
try
    for k=1:n
        [~,stub,ext]=fileparts(files{k});
        names{k}=[stub ext]; coralLeaf(names{k})
        [~,tag]=fileparts(tempname(work));
        stage{k}=['cct_transfer_' tag]; prior{k}=['cct_previous_' tag];
        draft=fullfile(work,stage{k});
        assert(isfile(files{k}) && dir(files{k}).bytes>0,...
            'CoralCT:EmptyFile','Cannot publish an empty file.')
        copyfile(files{k},draft);
        uploaded(k)=true;
        if ~isempty(reportStatus), reportStatus(['Uploading the ' upper(ext(2:end)) ' file to CoralCache...']); end
        mput(nets{k},draft);
        if ~isempty(reportStatus), reportStatus(['Verifying the ' upper(ext(2:end)) ' file on CoralCache...']); end
        coralCheckFile(nets{k},stage{k},files{k})
    end
    if ~isempty(reportStatus), reportStatus('Saving the verified files on CoralCache...'); end
    for k=1:n
        listing=dir(nets{k});
        exists=any(strcmp(names{k},{listing.name}));
        if onlyNew(k) && (exists || (endsWith(names{k},'.zip','IgnoreCase',true) && ...
                any(strcmpi(names{k},{listing.name}))))
            error('CoralCT:Conflict','The destination already exists. No overwrite was requested.')
        end
        if ~isempty(original{k})
            assert(exists,'CoralCT:Conflict','The original file is no longer available.')
            coralCheckFile(nets{k},names{k},original{k})
        end
        if exists
            if ~isempty(history{k})
                if ~isfolder(history{k}), mkdir(history{k}); end
                mget(nets{k},names{k},history{k});
                coralCheckFile(nets{k},names{k},fullfile(history{k},names{k}))
            end
            swapping(k)=1;
            rename(nets{k},names{k},prior{k});
            moved(k)=true; swapping(k)=0;
            if ~isempty(original{k}), coralCheckFile(nets{k},prior{k},original{k}); end
        end
        swapping(k)=2;
        rename(nets{k},stage{k},names{k});
        uploaded(k)=false; committed(k)=true; swapping(k)=0;
    end
catch failure
    if ~isempty(reportStatus), reportStatus('Upload interrupted. Checking the previous files on CoralCache...'); end
    uncertain=false;
    for k=n:-1:1
        % A failed acknowledgement does not prove the server did nothing.
        if swapping(k)>0
            try
                current=dir(nets{k}); live={current.name};
                hasFinal=any(strcmp(live,names{k}));
                hasPrior=any(strcmp(live,prior{k}));
                hasStage=any(strcmp(live,stage{k}));
                if swapping(k)==1
                    assert(xor(hasFinal,hasPrior) && hasStage)
                    moved(k)=hasPrior;
                else
                    assert(xor(hasFinal,hasStage) && hasPrior==moved(k))
                    committed(k)=hasFinal; uploaded(k)=hasStage;
                end
            catch
                warning('CoralCT:Recovery','Uncertain transfer of %s. Check %s and %s before retrying.',names{k},prior{k},stage{k})
                uncertain=true; continue
            end
        end
        if committed(k) || moved(k)
            try
                if committed(k)
                    coralCheckFile(nets{k},names{k},files{k})
                    rename(nets{k},names{k},stage{k}); uploaded(k)=true;
                end
                if moved(k)
                    check=dir(nets{k});
                    assert(~any(strcmp(names{k},{check.name})))
                    rename(nets{k},prior{k},names{k});
                end
            catch
                uncertain=true;
                warning('CoralCT:Recovery','Check CoralCache before retrying. Inspect %s and %s for %s.',prior{k},stage{k},names{k})
                continue
            end
        end
        if uploaded(k), try delete(nets{k},stage{k}); catch, end, end
    end
    if uncertain, error('CoralCT:Recovery','Transfer interrupted. Check the server recovery names in MATLAB before retrying.'), end
    rethrow(failure)
end
for k=find(moved)
    try delete(nets{k},prior{k});
    catch
        warning('CoralCT:Cleanup','Upload succeeded. Retained server backup %s.',prior{k})
    end
end
end

function yes=coralOwner(d,row,account,administrator)
yes=isscalar(row) && row>=2 && row<=size(d.textdata,1) && ~isempty(account) && ...
    (strcmp(account,administrator) || any(strcmp(account,strtrim(strsplit(d.textdata{row,6},'//')))));
end

function remove=coralConfirmCleanup(count,core,part,analyst)
% The new CSV is already safe. Cancelling or closing keeps all older files.
remove=false;
try
    key=core;
    if ~isempty(part),key=[core ' / ' part];end
    message=sprintf(['New CSV saved. Delete all %d previous CSV file(s) for %s on %s from CoralCache? ' ...
        'This includes earlier runs today. A verified local backup will be kept.'],count,analyst,key);
    choice=questdlg(message,'Previous growth results','Keep all','Delete previous','Keep all');
    remove=strcmp(choice,'Delete previous');
catch
    % If the dialog is unavailable, retain all results.
end
end

function [yes,day,revision]=coralResultName(filename,observer)
% Empty suffix = original, a..z = 1..26, aa = 27. Match the full observer.
yes=false; day=NaN; revision=0;
tok=regexp(filename,'^calcification_output_(.+)_([0-9]{1,2}-[^_./]+-[0-9]{4})([a-z]*)[.]csv$','tokens','once');
if isempty(tok) || (~isempty(observer) && ~strcmp(tok{1},observer)),return,end
try
    day=datenum(tok{2},'dd-mmm-yyyy');
    yes=isfinite(day) && strcmpi(datestr(day,'dd-mmm-yyyy'),tok{2});
catch
    return
end
if yes && numel(tok)>2
    for digit=double(tok{3})-double('a')+1
        revision=26*revision+digit;
    end
    yes=revision<flintmax;
end
end

function [names,dates,revisions]=coralResults(net,analyst)
% Newest first, regardless of the SFTP listing order or file modification
% time. Recalibration may change a file's timestamp without changing its date.
records=dir(net); names={}; dates=[]; revisions=[];
if isfield(records,'isdir'), records=records(~[records.isdir]); end
for k=1:numel(records)
    [yes,day,revision]=coralResultName(records(k).name,analyst);
    if yes
        names{end+1}=records(k).name; dates(end+1)=day; revisions(end+1)=revision;
    end
end
if numel(names)>1
    [~,order]=sortrows([dates(:),revisions(:)],[-1 -2]);
    names=names(order); dates=dates(order); revisions=revisions(order);
end
end

function [prior,leaf]=coralPublishGrowth(net,mapFile,draft,analyst,stamp,reportStatus)
% The MAT remains the current map. Each CSV is a separate, immutable name
% for this submission. Cleanup, when explicitly requested, sees only the
% snapshot of the analyst's older files taken before this upload.
[prior,days,revisions]=coralResults(net,analyst);
today=revisions(days==datenum(stamp,'dd-mmm-yyyy'));
suffix='';
if ~isempty(today)
    % Do not reuse gaps, even if an earlier revision was removed.
    n=max(today)+1;
    assert(n<flintmax,'CoralCT:CSV','Invalid result revision. Check the existing file names.')
    while n>0
        suffix=[char(double('a')+mod(n-1,26)) suffix]; %#ok<AGROW>
        n=floor((n-1)/26);
    end
end
leaf=['calcification_output_' analyst '_' stamp suffix '.csv'];
coralLeaf(leaf)
csv=fullfile(fileparts(draft),leaf);
movefile(draft,csv)
% Check again at commit. If a concurrent submission took the chosen CSV
% name, fail and roll back the pair instead of replacing that result.
coralPublish({net,net},{mapFile,csv},[false true],[],[],reportStatus);
end

function coralMakeCatalog(d,p)
% Retain the original header and the text/numeric column order.
assert(size(d.textdata,1)==size(d.data,1)+1 && size(d.textdata,2)>=10 && size(d.data,2)==14, ...
    'CoralCT:Directory','Unexpected catalog shape. No changes sent.')
heads={'name','piece','region','sub_region','genus','owner','notes','citation','acknowledgement','bibtex',...
    'hard_drive','flip','lat','lon','depth','month','year','file_size','unlocked','denslope','denintercept','ct','xraypos','dpi'};
if size(d.textdata,2)>=24, heads=d.textdata(1,1:24); end
text=d.textdata(2:end,1:10);
% Preserve the existing convention of quoting every note, including
% empty notes. Encode other text when it contains TSV syntax.
encoded=text;
wrap=contains(text,{char(9),newline,char(13),'"'});
wrap(:,7)=true;
encoded(wrap)=cellfun(@(v)['"' strrep(v,'"','""') '"'],text(wrap),'UniformOutput',false);
if isfield(d,'sampleLegacy') && d.sampleLegacy
    assert(all(cellfun('isempty',text(:,8:10)),'all'),'CoralCT:Metadata', ...
        'The 21-column sample catalog cannot store citation fields. No changes sent.')
    heads(8:10)=[];
    encoded=encoded(:,1:7);
end
values=[encoded num2cell(d.data)].';
fmt=[repmat('%s\t',1,size(encoded,2)) repmat('%.17g\t',1,13) '%.17g\r\n'];
content=[strjoin(heads,char(9)) char([13 10]) sprintf(fmt,values{:})];
payload=unicode2native(content,'UTF-8');
fid=fopen(p,'wb');
assert(fid>=0,'CoralCT:Directory','Cannot create the local directory file.')
closer=onCleanup(@()fclose(fid));
assert(fwrite(fid,payload,'uint8')==numel(payload),'CoralCT:Directory','Incomplete directory write.')
clear closer
loaded=coralCatalogRead(p);
assert(all(strcmp(loaded.textdata(2:end,1:10),text),'all') && isequal(size(loaded.data),size(d.data)) && ...
   isequal(isnan(loaded.data),isnan(d.data)) && ...
   ~any(abs(loaded.data-d.data)>1e-12.*max(abs(d.data),1),'all'), ...
   'CoralCT:Directory','Catalog validation failed. No changes sent.')
end

function [counts,means]=coralConfidence(ids,users,keys,values)
n=numel(ids); counts=zeros(n,1); means=nan(n,1);
scores=str2double(values(2:end)); names=users(2:end);
[present,index]=ismember(keys(2:end),ids);
ok=present & isfinite(scores) & scores~=0.001;
if any(ok), means=accumarray(index(ok),scores(ok),[n,1],@mean,NaN); end
if any(present)
    [~,~,who]=unique(names(present));
    pairs=unique([index(present),who],'rows');
    counts=accumarray(pairs(:,1),1,[n,1]);
end
end

function loaded=coralCatalogRead(file)
% Directory records are tab separated. A quoted note can span physical
% lines and contain tabs. Doubled quotes inside it are literal quotes.
fid=fopen(file,'rb');
assert(fid>=0,'CoralCT:DirectoryRead','Cannot open the downloaded directory.')
closer=onCleanup(@()fclose(fid));
info=dir(file);
bytes=fread(fid,Inf,'*uint8').';
assert(isscalar(info) && numel(bytes)==info.bytes,'CoralCT:DirectoryRead','Cannot read the downloaded directory.')
clear closer
if numel(bytes)>=3 && isequal(bytes(1:3),uint8([239 187 191])), bytes(1:3)=[]; end
assert(~isempty(bytes),'CoralCT:Directory','Empty directory.')
raw=native2unicode(bytes,'UTF-8');
assert(isequal(unicode2native(raw,'UTF-8'),bytes),'CoralCT:Directory','Invalid directory encoding.')
assert(~isempty(raw) && ~any(raw<3),'CoralCT:Directory','Empty or invalid directory.')
tabs=raw==9;
breaks=raw==10 | raw==13;
quotes=raw=='"';
q=find(quotes);
if ~isempty(q)
    % An escaped pair closes and immediately reopens a quoted span.
    % Reject stray quotes so a bad row cannot shift the access column.
    boundary=tabs | breaks | quotes;
    before=[true boundary(1:end-1)];
    after=[boundary(2:end) true];
    assert(mod(numel(q),2)==0 && all(before(q(1:2:end))) && all(after(q(2:2:end))),...
        'CoralCT:Directory','Invalid quotes in the core directory.')
    outside=mod(cumsum(quotes),2)==0;
    tabs=tabs & outside;
    breaks=breaks & outside;
end
% Mark only real separators. The two marker bytes were excluded above.
raw(tabs)=char(1);
raw(breaks)=char(2);
rows=regexp(raw,char(2),'split');
rows=rows(~cellfun('isempty',rows));
assert(numel(rows)>1,'CoralCT:Directory','Empty directory.')
parts=regexp(rows,char(1),'split');
widths=cellfun('length',parts);
loaded.sampleLegacy=all(widths==21);
assert(loaded.sampleLegacy || all(widths==24),'CoralCT:Directory','Incomplete directory row.')
fields=vertcat(parts{:});
wrapped=startsWith(fields,'"');
if any(wrapped,'all')
    fields(wrapped)=cellfun(@(v)regexprep(v(2:end-1),'""','"'),fields(wrapped),'UniformOutput',false);
end
% Older sample catalogs have seven text columns followed immediately
% by the same fourteen numeric fields. Verify before shifting indices.
if loaded.sampleLegacy
    expected={'name','piece','region','sub_region','genus','owner','notes', ...
        'hard_drive','flip','lat','lon','depth','month','year','file_size','unlocked', ...
        'denslope','denintercept','ct','xraypos','dpi'};
    assert(all(strcmpi(strtrim(fields(1,:)),expected)),'CoralCT:Directory','Unknown sample catalog layout.')
    blanks=repmat({''},size(fields,1),3);
    blanks(1,:)={'citation','acknowledgement','bibtex'};
    fields=[fields(:,1:7) blanks fields(:,8:end)];
end
names=fields(1,:);
assert(all(strcmpi(strtrim(names([1 2 6 19 20 21])),...
    {'name','piece','owner','unlocked','denslope','denintercept'})),...
    'CoralCT:Directory','Cannot identify ownership, access and calibration fields.')
numeric=strtrim(fields(2:end,11:24));
% str2double accepts thousands separators. The server stores plain
% numbers, so a stray comma must never turn a malformed flag into 1.
assert(~any(contains(numeric,','),'all'),'CoralCT:Directory','Invalid numeric punctuation.')
numbers=str2double(numeric);
assert(isreal(numbers) && ~any(isinf(numbers),'all') && ...
    ~any(isnan(numbers) & ~cellfun('isempty',numeric) & ~strcmpi(numeric,'NaN'),'all'),...
    'CoralCT:Directory','Invalid numeric directory fields.')
% Preserve identifiers with leading zeros and all empty columns.
loaded.textdata=[names;fields(2:end,1:10) repmat({''},size(numbers,1),14)];
loaded.data=numbers;
end

function coralEditEnd(net,work)
coralCloseRemote(net)
coralRemoveDraft(work)
end

function text=coralIssue(reason)
if startsWith(reason.identifier,'CoralCT:')
    text=reason.message;
else
    text='Could not confirm the change. Check the file, connection and server state before retrying.';
end
end

function [d,standard]=coralMetadataBatch(d,raw,isEdit,roster,login,admin)
if isfield(d,'sampleLegacy') && d.sampleLegacy && size(raw,2)==21
    raw=[raw(:,1:7) repmat({''},size(raw,1),3) raw(:,8:end)];
end
assert(size(raw,2)>=24 && size(raw,1)>1 && (isEdit || size(raw,1)==2),...
    'CoralCT:Metadata','Use a current template with one new scan or one or more metadata edits.')
seen=[]; standard=false;
for i=2:size(raw,1)
    fields=raw(i,1:10); numeric=raw(i,11:24);
    for j=1:10
        v=fields{j};
        if isempty(v) || (isnumeric(v) && isscalar(v) && isnan(v)),v='';end
        if isnumeric(v) && isscalar(v) && isfinite(v),v=num2str(v);end
        assert(ischar(v) && (isempty(v) || isrow(v)) && ~any(ismember(v,char([9 10 13]))),'CoralCT:Metadata','Invalid text in row %d.',i)
        fields{j}=v;
    end
    for j=1:14
        v=numeric{j};
        if isempty(v),v=NaN;end
        if ischar(v),v=str2double(v);end
        assert(isnumeric(v) && isreal(v) && isscalar(v) && ~isinf(v),'CoralCT:Metadata','Invalid number in row %d.',i)
        numeric{j}=v;
    end
    a=[numeric{:}];
    assert(all(isfinite(a([1:5 7 9:12]))) && ismember(a(1),1:3) && ismember(a(2),[0 1]) && ...
        abs(a(3))<=90 && abs(a(4))<=180 && a(7)==fix(a(7)) && a(10)~=0 && ismember(a(12),[0 1]) && ...
        (a(12) || (isfinite(a(13)) && isfinite(a(14)) && a(14)>0)),...
        'CoralCT:Metadata','Missing or invalid numeric metadata in row %d.',i)
    assert(~any(cellfun(@(s)isempty(strtrim(s)),fields([1 3:6]))),'CoralCT:Metadata','Required field missing in row %d.',i)
    for j=1:4,coralScanComponent(fields{j},j==2);end
    owners=strsplit(fields{6},'//','CollapseDelimiters',false);
    assert(all(ismember(owners,roster)),'CoralCT:Metadata','Unknown owner in row %d.',i)
    assert(~isempty(login),'CoralCT:Access','Sign in to submit metadata.')
    standard=strcmp(fields{3},'standards');
    if isEdit
        row=coralDirectoryRow(d,fields{1},fields{2},true);
        assert(~standard && ~ismember(row,seen) && coralOwner(d,row,login,admin),...
            'CoralCT:Access','Unapproved or duplicate section in row %d.',i)
        assert(strcmp(login,admin) || ismember(login,owners),'CoralCT:Access','An edit cannot remove your own ownership.')
        [oldAccount,oldPath]=coralScanRemote(d,row);
        seen(end+1)=row;
    elseif standard
        fields{2}='';
        row=2;
    else
        same=strcmp(d.textdata(2:end,1),fields{1});
        assert(~any(same & strcmp(d.textdata(2:end,2),fields{2})) && ~(any(same) && isempty(fields{2})),...
            'CoralCT:Conflict','The core or section already exists.')
        row=size(d.textdata,1)+1;
    end
    d.textdata(row,1:10)=fields;
    d.data(row-1,:)=a;
    [newAccount,newPath]=coralScanRemote(d,row);
    if isEdit
        assert(oldAccount==newAccount && strcmp(oldPath,newPath),'CoralCT:Metadata',...
            'Row %d would disconnect a scan from its files. Move the scan separately.',i)
    elseif ~standard
        possibleRows=find(d.data(:,1)==newAccount & strcmp(strrep(d.textdata(2:end,1),' ','_'),strrep(fields{1},' ','_')))+1;
        for j=possibleRows(:)'
            if j==row, continue,end
            [~,otherPath]=coralScanRemote(d,j);
            assert(~strcmp(otherPath,newPath),'CoralCT:Conflict','This server folder is already registered.')
        end
    end
end
end

function [m,lines,first]=coralAnnualRows(p)
% Keep free-text, older headers and trailing empty fields intact.
raw=char(coralFileBytes(p).');
lines=regexp(raw,'\r\n|\r|\n','split');
top=find(~cellfun('isempty',regexp(lines,'^\s*"?Top of Core"?\s*(,|$)','once')));
bottom=find(~cellfun('isempty',regexp(lines,'^\s*"?Bottom of Core"?\s*(,|$)','once')));
assert(isscalar(top) && isscalar(bottom) && bottom>top+2,'CoralCT:CSV','Missing annual growth rows. No results replaced.')
first=top+2;
m=nan(bottom-first,8);
for k=1:size(m,1)
    fields=strsplit(lines{first+k-1},',','CollapseDelimiters',false);
    assert(numel(fields)>=8,'CoralCT:CSV','Incomplete growth data.')
    fields=strtrim(strrep(fields(1:8),'"',''));
    v=str2double(fields);
    assert(all(isfinite(v(1:2))) && all(isfinite(v) | strcmpi(fields,'NaN') | cellfun('isempty',fields)),...
        'CoralCT:CSV','Invalid growth data.')
    m(k,:)=v;
end
end

function coralRecalibrate(src,dest,fit)
assert(isreal(fit) && numel(fit)==2 && all(isfinite(fit)) && fit(1)~=0,'CoralCT:Calibration','Invalid equation.')
[m,lines,start]=coralAnnualRows(src);
header=strsplit(lines{3},',','CollapseDelimiters',false);
assert(numel(header)>=3,'CoralCT:CSV','Invalid whole-core summary.')
hu=strtrim(strrep(header{3},'"','')); z=str2double(hu);
assert(isfinite(z) || strcmpi(hu,'NaN'),'CoralCT:CSV','Whole-core HU missing. Calibration has not been changed.')
header{2}=num2str((z-fit(2))/fit(1),15);
lines{3}=strjoin(header,',');
for k=1:size(m,1)
    row=start+k-1;
    fields=strsplit(lines{row},',','CollapseDelimiters',false);
    dens=(m(k,3)-fit(2))/fit(1);
    fields{4}=num2str(dens,15);
    fields{7}=num2str(dens*m(k,5),15);
    fields{8}=num2str(dens*m(k,6),15);
    lines{row}=strjoin(fields,',');
end
sep=regexp(char(coralFileBytes(src).'),'\r\n|\r|\n','match','once');
bytes=uint8(strjoin(lines,sep));
fp=fopen(dest,'wb');assert(fp>=0)
written=fwrite(fp,bytes,'uint8');assert(fclose(fp)==0 && written==numel(bytes))
test=coralAnnualRows(dest);
assert(isequaln(m(:,[1:3 5:6]),test(:,[1:3 5:6])),'CoralCT:CSV','Unexpected change to chronology or extension.')
end

function coralBindMenu(fig,buttons,selectors,quitButtons)
% Bind only the menu controls. Direct calls between nested functions are
% part of the same action, so they deliberately bypass this entry point.
controls=[buttons(:);selectors(:)];
setappdata(fig,'CoralMenuControls',controls)
setappdata(fig,'CoralMenuQuit',quitButtons(:))
for k=1:numel(controls)
    action=get(controls(k),'Callback');
    set(controls(k),'BusyAction','cancel','Callback', ...
        @(src,evt)coralMenuAction(src,evt,action))
end
end

function coralMenuAction(src,evt,action)
if ~isgraphics(src) || ~strcmp(src.Visible,'on') || ~strcmp(src.Enable,'on'),return,end
fig=ancestor(src,'figure');
if isempty(fig) || isappdata(fig,'CoralMenuActive') || isappdata(fig,'CoralQuitPrompt'),return,end
controls=getappdata(fig,'CoralMenuControls');
quit=getappdata(fig,'CoralMenuQuit');
% Lock the return button before it appears on the next screen as well.
state.controls=coralEnabledControls(controls);
state.quit=coralEnabledControls(quit);
setappdata(fig,'CoralMenuActive',state)
finish=onCleanup(@()coralFinishMenu(fig));
set([state.controls;state.quit],'Enable','off')
drawnow nocallbacks
if isgraphics(fig) && isgraphics(src)
    action(src,evt);
end
% Drain any pre-paint double clicks while the guard is still in place.
if isgraphics(fig),drawnow,end
end

function enabled=coralEnabledControls(items)
items=items(isgraphics(items));
enabled=items(arrayfun(@(item)strcmp(item.Enable,'on'),items));
enabled=enabled(:);
end

function coralViewerMenuReady(fig)
% Scan-open callbacks remain active throughout the viewer's event loop.
% Permit Quit here, while leaving the old navigation controls locked.
if ~isgraphics(fig) || ~isappdata(fig,'CoralMenuActive'),return,end
state=getappdata(fig,'CoralMenuActive');
set(state.quit(isgraphics(state.quit)),'Enable','on')
state.quit=gobjects(0,1);
setappdata(fig,'CoralMenuActive',state)
end

function coralFinishMenu(fig)
if ~isgraphics(fig) || ~isappdata(fig,'CoralMenuActive'),return,end
state=getappdata(fig,'CoralMenuActive');
items=[state.controls;state.quit];
set(items(isgraphics(items)),'Enable','on')
rmappdata(fig,'CoralMenuActive')
end

function tf=coralMenuOpening(fig)
tf=false;
if isappdata(fig,'CoralMenuActive')
    state=getappdata(fig,'CoralMenuActive');
    tf=~isempty(state.quit);
end
end

function coralMenuConfirmQuit(fig,asking)
if ~isappdata(fig,'CoralMenuControls') || isappdata(fig,'CoralMenuActive'),return,end
if asking
    if isappdata(fig,'CoralQuitPrompt'),return,end
    items=coralEnabledControls(getappdata(fig,'CoralMenuControls'));
    items=items(arrayfun(@(item)strcmp(item.Visible,'on'),items));
    if isempty(items),return,end
    setappdata(fig,'CoralQuitPrompt',items)
    set(items,'Enable','off')
elseif isappdata(fig,'CoralQuitPrompt')
    items=getappdata(fig,'CoralQuitPrompt');
    set(items(isgraphics(items)),'Enable','on')
    rmappdata(fig,'CoralQuitPrompt')
end
end

function coralFreeBusy(fig)
if isgraphics(fig), setappdata(fig,'CoralBusy',false); end
end

function rows=coralReadTable(path,n)
f=fopen(path,'r');
assert(f>=0,'CoralCT:MissingFile','Could not open a required table.')
finish=onCleanup(@()fclose(f));
columns=textscan(f,repmat('%s',1,n),'Delimiter',',','EndOfLine','\n');
rows=[columns{:}];
assert(size(rows,2)==n && ~isempty(rows),'CoralCT:InvalidTable','Unexpected table layout.')
end

function [row,add,delta,seen]=coralLogDelta(rows,user,key,stamp,n,confidence,c,t)
row={user,key,stamp,num2str(n),num2str(confidence),num2str(c(1)),num2str(c(2)),num2str(t)};
assert(~any(contains(row,{',',char(10),char(13)})))
idx=strcmp(rows(:,1),user) & strcmp(rows(:,2),key);
add=~any(idx);
old=str2double(rows(idx,4));
assert(all(isfinite(old)),'CoralCT:Log','Unrecognized band count in log.')
delta=max(0,n-max([0;old(:)]));
seen=any(all(strcmp(rows(idx,:),repmat(row,nnz(idx),1)),2));
end
function coralScanComponent(part,allowEmpty)
if isstring(part) && isscalar(part) && ~ismissing(part), part=char(part); end
if allowEmpty && ischar(part) && isempty(part), return, end
if ~ischar(part) || ~isrow(part) || isempty(strtrim(part)) || ...
        ~strcmp(part,strtrim(part)) || any(part<32) || ...
        any(ismember(part,'/\:*?"<>|[]{}')) || any(strcmp(part,{'.','..'}))
    error('CoralCT:InvalidSection','Invalid file or folder component in scan metadata.')
end
end

function [scanName,scanPart,isCT,folder]=coralLocalIdentity(root)
% Read literal section labels. importdata converts 01 to 1.
ctPath=fullfile(root,'dicoms');
rayPath=fullfile(root,'Xray');
isCT=isfile(fullfile(ctPath,'CoreMetaData.csv'));
if isCT==isfile(fullfile(rayPath,'CoreMetaData.csv'))
    error('CoralCT:InvalidSection','Choose a scan folder with exactly one CT or X-ray metadata file.')
end
folder=rayPath;
if isCT, folder=ctPath; end
lines=regexp(fileread(fullfile(folder,'CoreMetaData.csv')),'\r\n|\n|\r','split');
scanName=lines{1}; scanPart='';
if numel(lines)>1, scanPart=lines{2}; end
if numel(lines)>2 && any(~cellfun('isempty',lines(3:end)))
    error('CoralCT:InvalidSection','The saved scan has ambiguous metadata.')
end
coralScanComponent(scanName,false)
coralScanComponent(scanPart,true)
end

function titleText=coralSavedCaption(root)
titleText='none';
try
    [id,section]=coralLocalIdentity(root);
    if ~isempty(section), id=[id '/' section]; end
    titleText=id;
catch
    % A missing last scan is normal on first use.
end
end

function [account,folder]=coralScanRemote(catalog,textRow)
id=catalog.textdata{textRow,1}; part=catalog.textdata{textRow,2};
area=catalog.textdata{textRow,3}; subarea=catalog.textdata{textRow,4};
coralScanComponent(id,false)
coralScanComponent(part,true)
coralScanComponent(area,false)
coralScanComponent(subarea,true)
account=catalog.data(textRow-1,1);
if ~ismember(account,[1 2 3])
    error('CoralCT:InvalidSection','Unsupported server in the section directory.')
end
folder=['coralct/hd1/' area '/'];
if ~isempty(subarea), folder=[folder subarea '/']; end
folder=[folder id];
if ~isempty(part), folder=[folder '/' part]; end
if account~=2, folder(folder==' ')='_'; end
end

function txtRow=coralCheckCurrent(cached,fresh,core,part,login,administrator)
txtRow=coralDirectoryRow(cached,core,part,true);
liveRow=coralDirectoryRow(fresh,core,part,true);
if ~canViewSection(cached,txtRow-1,login,administrator) || ...
        ~canViewSection(fresh,liveRow-1,login,administrator)
    error('CoralCT:Access','You do not have permission to open this scan section.')
end
% Preserve existing UI indices. A row reorder is harmless. A changed path,
% acquisition, owner-dependent scale, flip setting or calibration is not.
cols=[1 2 6 7 10:14];
if min(size(fresh.data,2),size(cached.data,2))<14 || ...
    ~isequaln(fresh.textdata(liveRow,1:6),cached.textdata(txtRow,1:6)) || ...
    ~isequaln(fresh.data(liveRow-1,cols),cached.data(txtRow-1,cols))
    error('CoralCT:Access','The section metadata changed. Save locally and sign in again before continuing.')
end
end
function result=coralScanFolder(working,scanName,part,isCT,keep,readOnly)
if readOnly
    basePath=fullfile(working,'my_corals','current_scan_view_only');
elseif keep
    basePath=fullfile(working,'my_corals',scanName,part);
else
    basePath=fullfile(working,'my_corals','current_scan');
end
if isCT, result=fullfile(basePath,'dicoms'); else, result=fullfile(basePath,'Xray'); end
end
function names=coralGrowthFiles(entries,labels)
names={}; keys=zeros(numel(entries),3);
if isfield(entries,'isdir'), entries=entries(~[entries.isdir]); end
for k=1:numel(entries)
    token=regexp(entries(k).name,'^calcification_output_(.+)_([^_]*[0-9][^_]*)\.csv$','tokens','once');
    if isempty(token), continue, end
    observer=find(strcmp(labels,token{1}),1);
    if isempty(observer), continue, end
    % Keep legacy date formats downloadable, even when they cannot be sorted.
    [dated,day,revision]=coralResultName(entries(k).name,token{1});
    if ~dated, day=-Inf; revision=0; end
    names{end+1}=[token{1} '_' token{2}]; %#ok<AGROW>
    keys(numel(names),:)=[observer day revision];
end
if numel(names)>1
    [~,order]=sortrows(keys(1:numel(names),:),[1 -2 -3]);
    names=names(order);
end
end

function name=coralScanMat(prefix,core,part)
name=[prefix core];
if ~isempty(part), name=[name '_' part]; end
name=[name '.mat'];
coralScanComponent(name,false)
end

function coralCheckLocalMap(folder,prefix,core,part,isCT,rows,columns)
file=fullfile(folder,coralScanMat(prefix,core,part));
if ~isfile(file), return, end
fields=whos('-file',file);
u=fields(strcmp({fields.name},'userBands'));
if ~isscalar(u) || ~ismember(u.class,{'double','single','logical','uint16','int16','uint32','int32','uint8','int8'}) || ...
        u.complex || (isCT && (numel(u.size)>3 || ~isequal(u.size(1:2),[rows columns]))) || ...
        (~isCT && (numel(u.size)~=2 || u.size(1)~=columns))
    error('CoralCT:InvalidMap','The saved band map does not match this scan. No map has been changed.')
end
angleField=fields(strcmp({fields.name},'x_ang'));
if ~isempty(angleField) && prod(angleField.size)>0
    a=load(file,'x_ang');
    if ~isnumeric(a.x_ang) || ~isscalar(a.x_ang) || ~isreal(a.x_ang) || ~isfinite(a.x_ang)
        error('CoralCT:InvalidMap','Invalid saved rotation. No map has been changed.')
    end
end
end
function coralPromoteScan(sourceRoot,destination,keep,prefix,core,part,rows,columns)
[parent,media]=fileparts(destination);
if ~isfolder(parent), mkdir(parent), end
incoming=fullfile(sourceRoot,media);
names={media};
if strcmp(media,'dicoms'), names{end+1}='dicoms.zip'; end
if ~keep
    names={'dicoms','Xray','dicoms.zip','xray.tiff'};
end
backup=tempname(fileparts(sourceRoot));
mkdir(backup)
hasHistory=false;
sameSection=false;
try
    [oldID,oldPart,oldCT]=coralLocalIdentity(parent);
    sameSection=strcmp(oldID,core) && strcmp(oldPart,part) && oldCT==strcmp(media,'dicoms');
catch
    % A first download has no previous metadata.
end
try
    for k=1:numel(names)
        oldPath=fullfile(parent,names{k});
        if ~isfolder(oldPath), continue, end
        previous=dir(oldPath);
        previous=previous(~[previous.isdir]);
        keepList=endsWith({previous.name},{'.mat','.csv','.bak','.previous'},'IgnoreCase',true);
        historyPath=fullfile(oldPath,'CoralCT_recovery');
        if isfolder(historyPath)
            % Preserve recovered outputs even when a new media tree replaces
            % the last scan. A failed copy leaves the entire old tree intact.
            if sameSection && strcmp(names{k},media)
                historyTarget=fullfile(incoming,'CoralCT_recovery');
            else
                historyTarget=fullfile(backup,'analysis',names{k},'CoralCT_recovery');
                mkdir(fileparts(historyTarget))
                hasHistory=true;
            end
            if isfolder(historyTarget)
                error('CoralCT:InvalidMap','Unexpected recovery folder in downloaded scan.')
            end
            copyfile(historyPath,historyTarget)
        end
        if any(keepList & ~strcmpi({previous.name},'CoreMetaData.csv'))
            priorFolder=fullfile(backup,'analysis',names{k});
            if ~isfolder(priorFolder), mkdir(priorFolder), end
            for n=find(keepList(:))'
                fname=previous(n).name;
                copyfile(fullfile(oldPath,fname),fullfile(priorFolder,fname))
                if sameSection && strcmp(names{k},media) && ~isfile(fullfile(incoming,fname))
                    copyfile(fullfile(oldPath,fname),fullfile(incoming,fname))
                end
            end
            hasHistory=true;
        end
    end
    if sameSection
        mapName=coralScanMat(prefix,core,part);
        priorFile=fullfile(destination,mapName);
        nextFile=fullfile(incoming,mapName);
        if isfile(priorFile) && isfile(nextFile) && ~coralEqualMaps(priorFile,nextFile)
            pick=questdlg('The saved band map differs from the server copy. Both can be recovered. Which map should open?',...
                'Different band maps','Local map','Server map','Cancel','Cancel');
            if strcmp(pick,'Local map')
                copyfile(nextFile,fullfile(backup,'server-map.mat'))
                copyfile(priorFile,nextFile,'f')
            elseif ~strcmp(pick,'Server map')
                error('CoralCT:OpenCanceled','Opening canceled. The saved scan is unchanged.')
            end
        end
        coralCheckLocalMap(incoming,prefix,core,part,strcmp(media,'dicoms'),rows,columns)
    end
catch e
    rmdir(backup,'s')
    rethrow(e)
end
% Move existing trees aside without modifying them. Only publish the new
% trees after all previous files and folders have been secured.
moved=false(size(names));
installed=false(size(names));
try
    for k=1:numel(names)
        existing=fullfile(parent,names{k});
        if isfile(existing) || isfolder(existing)
            movefile(existing,fullfile(backup,names{k}))
            moved(k)=true;
        end
    end
    for k=1:numel(names)
        newPath=fullfile(sourceRoot,names{k});
        if isfile(newPath) || isfolder(newPath)
            movefile(newPath,fullfile(parent,names{k}))
            installed(k)=true;
        end
    end
catch e
    try
        for k=find(installed), movefile(fullfile(parent,names{k}),fullfile(sourceRoot,names{k})), end
        for k=find(moved), movefile(fullfile(backup,names{k}),fullfile(parent,names{k})), end
        rmdir(backup,'s')
    catch
        error('CoralCT:OpenRollback','Could not restore all previous files. Recovery folder is %s',backup)
    end
    rethrow(e)
end
try
    for k=find(moved)
        prior=fullfile(backup,names{k});
        if isfolder(prior), rmdir(prior,'s'), else, delete(prior), end
    end
    if hasHistory
        [root,label]=fileparts(backup);
        preserve=fullfile(root,['CoralCT_recovery_' label]);
        movefile(backup,preserve)
        fprintf('Previous analysis saved in %s\n',preserve)
    else
        rmdir(backup,'s')
    end
catch
    fprintf('Retained prior files in %s\n',backup)
end
end

function same=coralEqualMaps(first,second)
one=dir(first); two=dir(second);
same=isscalar(one) && isscalar(two) && one.bytes==two.bytes;
if ~same, return, end
a=fopen(first,'rb'); if a<0, same=false; return, end
closeA=onCleanup(@() fclose(a));
b=fopen(second,'rb'); if b<0, same=false; return, end
closeB=onCleanup(@() fclose(b));
remaining=double(one.bytes);
while remaining>0
    wanted=min(remaining,65536);
    [chunkA,countA]=fread(a,wanted,'*uint8');
    [chunkB,countB]=fread(b,wanted,'*uint8');
    if countA~=wanted || countB~=wanted || ~isequal(chunkA,chunkB)
        same=false;
        return
    end
    remaining=remaining-wanted;
end
same=ftell(a)==one.bytes && ftell(b)==two.bytes;
end
function out = coralXrayPaths(upper,lower,clicks,h,z,count)
% Keep the original random seed distribution and nearest-point tie rule.
% Each candidate column has one deterministic answer. A zero gradient
% follows a vertical path. NaNs and absent intersections remain missing.
out = NaN(1,count);
if numel(clicks)<2 || ~any(isfinite(upper)), return, end
top = max(upper);
slope = gradient(lower*z/h);
left = min(clicks); span = max(clicks)-left-1;
seeds = left:left+span;
possible = isfinite(slope(seeds)) & isfinite(lower(seeds)) & lower(seeds)<=top;
if ~any(possible), return, end
lengths = NaN(size(lower)); tried = false(size(lower));
tried(seeds(~possible)) = true;
filled = 0;
for pass = 1:32
    % Draw only the number still required, matching scalar rand calls.
    draws = round(rand(count-filled,1)*span+left);
    unseen = unique(draws(~tried(draws)));
    if pass==32, unseen = seeds(~tried(seeds)); end
    for k = reshape(unseen,1,[])
        tried(k) = true;
        zz = lower(k):.1:top;
        xx = k-(zz-zz(1))*slope(k);
        keep = xx>=1 & xx<=numel(lower);
        xx = xx(keep); zz = zz(keep);
        [err,j] = min(abs(zz-reshape(upper(round(xx)),1,[])));
        if err<=1
            lengths(k) = sqrt(((xx(j)-k)*h)^2+(z*(zz(j)-zz(1)))^2);
        end
    end
    accepted = lengths(draws);
    accepted = accepted(isfinite(accepted));
    out(filled+(1:numel(accepted))) = accepted;
    filled = filled+numel(accepted);
    if filled==count || (filled==0 && all(tried(seeds))), return, end
end
% With sparse overlap, sample the same distribution conditioned on valid
% columns instead of waiting through millions of independent rejections.
valid = isfinite(lengths(seeds));
if ~any(valid), return, end
w = ones(size(seeds)); w([1 end]) = .5;
edges = [0 cumsum(w(valid))];
choices = seeds(valid);
out(filled+1:count) = lengths(choices(discretize(rand(1,count-filled)*edges(end),edges)));
end
function destination = coralPrepare(root,operation,params,report,scale)
% Isolate preparation from the currently open viewer and its saved map.
% Only publish a completed series, never overwrite a previous one.
destination = '';
if strcmp(operation,'dicoms')
    requested = operation;
else
    g = coralStack(root,true,@(f)report(.35*f),@coralAskSpacing);
    if ~isempty(g.notice)
        choice = questdlg([g.notice newline 'Continue preparation?'],'Check DICOM geometry','Continue','Cancel','Cancel');
        if ~strcmp(choice,'Continue'), return, end
    end
    requested = operation;
    ratio = 1;
    if strcmp(operation,'resized'), ratio = params; end
    [data,g] = coralReadPrep(g,ratio,@(f)report(.25+.25*f));
    switch operation
        case 'rotated'
            [data,g] = coralPermutePrep(data,g,params);
            if abs(diff(g.pitch(1:2)))>1e-5
                choice = questdlg(sprintf(['Preserving both endpoints yields pixel sizes %g and %g mm. ' ...
                    'This stack needs square pixels before quantitative use in CoralCT. Continue?'],g.pitch(1:2)), ...
                    'Check rotation','Continue','Cancel','Cancel');
                if ~strcmp(choice,'Continue'), return, end
            end
        case 'resized'
            % Averaging is complete.
        otherwise
            requested = 'cropped';
            rect = coralCropRect(data,g,operation,scale);
            if isempty(rect), return, end
            [data,g] = coralCropPrep(data,g,operation,rect);
    end
end
destination = fullfile(root,requested);
number = 1;
while isfolder(destination) || isfile(destination)
    number = number+1;
    destination = fullfile(root,sprintf('%s_%d',requested,number));
end
% A private sibling tree keeps partial output out of future file lists.
[~,token] = fileparts(tempname(root));
stage = fullfile(root,['.' token]);
[ok,msg] = mkdir(stage);
if ~ok || ~isempty(msg), error('CoralCT:Prepare','Cannot create output folder. %s',msg), end
guard = onCleanup(@()coralCleanStage(stage));
if strcmp(operation,'dicoms')
    coralTiffSeries(root,stage,params,report)
else
    coralWritePrep(data,g,stage,@(f)report(.5+.5*f))
end
if isfolder(destination) || isfile(destination)
    error('CoralCT:Prepare','The requested destination appeared during preparation. Try again.')
end
[ok,msg] = movefile(stage,destination);
if ~ok, error('CoralCT:Prepare','Could not finish this series. %s',msg), end
end

function coralCleanStage(stage)
if isfolder(stage), rmdir(stage,'s'); end
end

function [data,g] = coralReadPrep(g,ratio,report)
% Keep paired physical coordinates, headers and raw stored values.
% For divisible stacks use complete blocks of consecutive planes. For
% other sizes weight overlaps with uniform bins spanning the full stack,
% so no partial last block is lost or assigned a false spacing.
validateattributes(ratio,{'numeric'},{'real','scalar','positive','finite','<=',1});
n = numel(g.paths);
m = max(1,ceil(n*ratio));
dz = n/m;
src = g;
g.headers = cell(1,m);
done = 0; raw = [];
for k = 1:m
    % Integer edges in these scaled coordinates avoid drifting boundaries.
    a = (k-1)*n; b = k*n;
    lo = floor(a/m)+1; hi = ceil(b/m);
    g.headers{k} = src.headers{lo};
    block = 0;
    for j = lo:hi
        if j~=done
            raw = dicomread(src.paths{j});
            if ~ismatrix(raw), error('CoralCT:Geometry','Expected one grayscale plane per file.'), end
            if ratio~=1, raw = imresize(raw,ratio); end
            if j==1
                data = zeros(size(raw,1),size(raw,2),m,'like',raw);
            elseif ~isa(raw,class(data))
                error('CoralCT:Geometry','The source pixel representation changes within the stack.')
            end
            done = j;
        end
        if lo==hi
            block = raw;
        else
            fraction = (min(b,j*m)-max(a,(j-1)*m))/n;
            block = block+fraction*double(raw);
        end
    end
    data(:,:,k) = block;
    report(k/m)
end
shift = (1./[ratio ratio 1/dz]-1)/2;
g.first = src.first+src.dirs*(src.pitch.*shift).';
g.pitch = src.pitch.*[1/ratio 1/ratio dz];
g.size = [size(data,1) size(data,2) m];
if m~=n
    g.loc = src.loc(1)+(shift(3)+(0:m-1)*dz)*median(diff(src.loc));
end
end

function [out,g] = coralPermutePrep(data,g,p)
validateattributes(p,{'numeric'},{'real','row','numel',3,'integer'});
if ~isequal(sort(p),[1 2 3]), error('CoralCT:Geometry','Use each dimension 1, 2 and 3 exactly once.'), end
out = permute(data,p);
g.pitch = g.pitch(p);
g.dirs = g.dirs(:,p);
g.size = g.size(p);
if p(3)~=3
    % A former Z axis now lies in the image. Regrid that axis alone,
    % interpolating one plane at a time. Include both voxel centers.
    axisZ = find(p==3);
    other = 3-axisZ;
    oldCount = g.size(axisZ);
    span = (oldCount-1)*g.pitch(axisZ);
    newCount = max(2,1+round(span/g.pitch(other)));
    if newCount~=oldCount
        g.size(axisZ) = newCount;
        output = zeros(g.size,'like',out);
        q = linspace(1,oldCount,newCount).';
        for k = 1:g.size(3)
            slab = double(out(:,:,k));
            if axisZ==2, slab = slab.'; end
            slab = interp1(1:oldCount,slab,q,'linear');
            if axisZ==2, slab = slab.'; end
            output(:,:,k) = slab;
        end
        out = output;
        g.pitch(axisZ) = span/(newCount-1);
    end
    g.headers = repmat(g.headers(1),1,g.size(3));
end
if ~isequal(p,[1 2 3])
    normal = cross(g.dirs(:,2),g.dirs(:,1));
    g.loc = normal'*g.first+(0:g.size(3)-1)*g.pitch(3)*sign(normal'*g.dirs(:,3));
end
end

function [xy,proj] = coralCropAxes(data,mode)
switch mode
    case 'axial'
        xy = [2 1];
        if nargout>1, proj = max(data,[],3); end
    case 'sagittal'
        xy = [1 3];
        if nargout>1, proj = reshape(max(data,[],2),size(data,1),[]).'; end
    case 'coronal'
        xy = [2 3];
        if nargout>1, proj = reshape(max(data,[],1),size(data,2),[]).'; end
    otherwise
        error('CoralCT:Geometry','Unknown crop view.')
end
end

function rectangle = coralCropRect(data,g,mode,scale)
rectangle = [];
[xy,proj] = coralCropAxes(data,mode);
f = uifigure('Name','Draw the region to retain','Position',scale*[50 100 800 800],'Color','k');
guard = onCleanup(@()delete(f(isgraphics(f))));
ax = uiaxes(f,'Units','normalized','Position',[.06 .06 .88 .88]);
imagesc(ax,proj)
set(ax,'YDir','normal','DataAspectRatio',[1./g.pitch(xy) 1],'Colormap',bone(256))
axis(ax,'tight')
try
    roi = drawrectangle(ax);
    if isgraphics(f) && ~isempty(roi) && isvalid(roi), rectangle = roi.Position; end
catch err
    if isgraphics(f), rethrow(err), end
end
end

function [out,g] = coralCropPrep(data,g,mode,r)
xy = coralCropAxes(data,mode);
if numel(r)~=4 || any(~isfinite(r)) || any(r(3:4)<=0)
    error('CoralCT:Geometry','Select a rectangle containing image pixels.')
end
first = [1 1 1]; last = g.size;
first(xy) = max(1,round(r(1:2)));
last(xy) = min(last(xy),round(r(1:2)+r(3:4)));
if any(first>last), error('CoralCT:Geometry','The selection misses the image.'), end
z = first(3):last(3);
out = data(first(1):last(1),first(2):last(2),z);
g.first = g.first+g.dirs*((first-1).*g.pitch).';
g.size = last-first+1;
g.loc = g.loc(z); g.headers = g.headers(z);
end

function coralWritePrep(data,g,stage,report)
series = dicomuid;
if g.size(3)<2, error('CoralCT:Geometry','Retain at least two planes so that the output can be opened as a stack.'), end
for k = 1:g.size(3)
    d = g.headers{k};
    d.Width = g.size(2); d.Height = g.size(1);
    d.Rows = g.size(1); d.Columns = g.size(2);
    d.ImageOrientationPatient = [g.dirs(:,2);g.dirs(:,1)];
    d.ImagePositionPatient = g.first+g.dirs(:,3)*((k-1)*g.pitch(3));
    d.SliceLocation = g.loc(k);
    d.SliceThickness = g.pitch(3);
    d.SpacingBetweenSlices = g.pitch(3);
    d.PixelSpacing = g.pitch(1:2).';
    d.InstanceNumber = k; d.SeriesInstanceUID = series;
    d.SOPInstanceUID = dicomuid;
    d.MediaStorageSOPInstanceUID = d.SOPInstanceUID;
    path = fullfile(stage,sprintf('%05d.dcm',k));
    dicomwrite(data(:,:,k),path,d);
    report(k/g.size(3))
end
end

function coralTiffSeries(root,stage,v,report)
files = dir(root);
files([files.isdir] | startsWith({files.name},'._') | ...
    ~endsWith({files.name},{'.tif','.tiff'},'IgnoreCase',true)) = [];
if isempty(files), error('CoralCT:Prepare','The selected folder has no TIFF images.'), end
uid = dicomuid;
study = dicomuid;
for k = 1:numel(files)
    file = fullfile(root,files(k).name);
    info = imfinfo(file);
    if numel(info)~=1, error('CoralCT:Prepare','Expected one plane per TIFF file.'), end
    raw = imread(file,'Info',info);
    if k==1, dims = size(raw); end
    if ~ismatrix(raw) || ~isequal(size(raw),dims) || ...
            any(~isfinite(raw(:)) | raw(:)<0 | raw(:)>65535)
        error('CoralCT:Prepare','Expected equal-sized grayscale TIFF planes with unsigned values up to 65535.')
    end
    d = struct('Modality','CT','PatientName',v.name,'PatientID','dicoms', ...
        'StudyInstanceUID',study,'SeriesInstanceUID',uid,'InstanceNumber',k, ...
        'SeriesNumber',1,'StudyDate',char(datetime('today','Format','yyyyMMdd')), ...
        'RescaleIntercept',-1000+4000*v.intercept,'RescaleSlope',4000*v.slope, ...
        'SliceLocation',k*v.step,'ImagePositionPatient',[0;0;k*v.step], ...
        'ImageOrientationPatient',[1;0;0;0;1;0],'SliceThickness',v.step, ...
        'SpacingBetweenSlices',v.step,'PixelSpacing',[v.pitch;v.pitch]);
    dicomwrite(uint16(raw),fullfile(stage,sprintf('%05d.dcm',k)),d);
    report(k/numel(files))
end
end

function coralRestorePrep(button,enabledBefore)
if isgraphics(button), delete(button), end
enabledBefore = enabledBefore(isgraphics(enabledBefore));
if ~isempty(enabledBefore), set(enabledBefore,'Enable','on'), end
end
function [r,c] = coralAxialBounds(img)
% Keep the usual threshold. Empty or degenerate support uses the full plane.
r = []; c = [];
delta = img-min(img(:));
peak = max(delta(:));
if isfinite(peak) && peak>0
    [r,c] = find(imbinarize(double(delta)/double(peak).*255));
end
if isempty(r) || min(r)==max(r) || min(c)==max(c)
    r = [1;max(2,size(img,1))]; c = [1;max(2,size(img,2))];
end
end
function [changed,removed,count] = coralChangeSummary(prior,next,ct)
n = size(prior,2+ct);
old = reshape(prior,[],n);
new = reshape(next,[],n);
differs = old~=new;
removed = nnz(any(old,1) & ~any(new,1));
changed = nnz(any(differs,1))-removed;
count = nnz(differs & old~=0);
end
function [names,next] = coralSnapNames(entries)
% Accept previous exports, sort by numeric ID and avoid reusing a gap.
names = {};
numbers = [];
for kShot=1:numel(entries)
    tok = regexpi(entries{kShot},'^Screenshot_?(\d+)\.(png|jpg|jpeg|tif|tiff)$','tokens','once');
    if isempty(tok), continue, end
    current = str2double(tok{1});
    if ~isfinite(current) || current>=flintmax
        error('CoralCT:ImageId','Screenshot ID is out of range.')
    end
    names{end+1} = entries{kShot};
    numbers(end+1) = current;
end
[~,order] = sort(numbers);
names = names(order);
next = sprintf('Screenshot_%05d.png',max([0 numbers])+1);
end

function mm = coralMapDefaults(genus)
% Gaussian width and standard deviation in millimetres, in that order.
large = {'Montastrea','Orbicella','Diploastrea','Diploria','Pseudodiploria',...
    'Favia','Mussimilia','Mussismilia','Solenastrea'};
if any(strcmp(genus,large)), mm=[6 2]; else, mm=[4 1]; end
end

function [kernel,mm] = coralMapKernel(genus,dx,mm)
if isempty(mm), mm=coralMapDefaults(genus); end
assert(isnumeric(mm) && isreal(mm) && isequal(size(mm),[1 2]) && ...
    all(isfinite(mm)) && all(mm>=0.1 & mm<=20),...
    'CoralCT:MapFilter','Enter a width and standard deviation from 0.1 to 20 mm.')
assert(isnumeric(dx) && isscalar(dx) && isreal(dx) && isfinite(dx) && dx>0,...
    'CoralCT:MapSpacing','Check horizontal voxel spacing before mapping.')
% Preserve the previous operation order, including half-pixel rounding.
mm=double(mm);
scale=(1./dx).*0.1;
width=max(1,round((10*mm(1))*scale));
sigma=(10*mm(2))*scale;
assert(width<=max(1024,round(60*scale)) && isfinite(sigma) && sigma>0,...
    'CoralCT:MapFilter','This filter is too wide for the image resolution. Decrease its width.')
kernel=fspecial('gaussian',width,sigma);
assert(all(isfinite(kernel(:))) && any(kernel(:)>0),'CoralCT:MapFilter',...
    'This standard deviation is too small for the voxel spacing. Increase it.')
end

function [mask,threshold,filtered]=coralMapSlice(plane,kernel,regional)
% Map a whole unrotated axial slice. Keep the original imfilter input
% class, then promote the filtered result as in the original double buffer.
if regional, plane(plane<52)=-1000; end
filtered=double(imfilter(plane,kernel,'replicate'));
threshold=multithresh(filtered,1);
if ~(threshold > -800)
    candidates=multithresh(filtered,3);
    if candidates(2)>-800
        threshold=candidates(2);
    elseif candidates(3)>-800
        threshold=candidates(3);
    else
        threshold=NaN;
    end
end
mask=filtered>threshold;
mask([1 end],:)=false;
mask(:,[1 end])=false;
end

function useCutoff=coralMapRegional(owner,region,calibration)
% The regional 52 HU adjustment applies only to this calibration.
useCutoff=strcmp(owner,'TomDeCarlo') && ...
    (strcmp(region,'Eastern Australia') || strcmp(region,'New Caledonia')) && ...
    ~isempty(calibration) && calibration(1)==703.96;
end

function [mm,invalid]=coralMapRestore(saved,genus,dx)
mm=coralMapDefaults(genus);
invalid=false;
if ~isfield(saved,'coreMapFilter'), return, end
f=saved.coreMapFilter;
try
    assert(isstruct(f) && isscalar(f) && isscalar(f.widthMM) && isscalar(f.sigmaMM) && ...
        isnumeric(f.widthMM) && isnumeric(f.sigmaMM))
    [~,mm]=coralMapKernel(genus,dx,[double(f.widthMM) double(f.sigmaMM)]);
catch
    invalid=true;
end
end

function [chosen,applied]=coralMapPreview(X,dx,dz,genus,initial,regional)
% Inspect three unrotated slices. Only Apply commits settings to the caller.
preset=coralMapDefaults(genus);
if isempty(initial), initial=preset; end
chosen=initial; applied=false;
layers=size(X,3);
assert(~isempty(X) && ndims(X)<=3 && isscalar(dz) && isfinite(dz) && dz>0,...
    'CoralCT:MapPreview','Check the CT volume and slice spacing before previewing.')
baseKernel=coralMapKernel(genus,dx,preset);
baseArea=nan(1,layers);
cache=cell(1,3);
displayed=[]; busy=false;
ink=[0.075 0.23 0.29]; accent=[0.04 0.40 0.43];
paper=[0.94 0.97 0.97]; pale=[0.87 0.93 0.93];
sky=[0.89 0.95 0.95]; navy=[0.045 0.12 0.18];
monitor=get(groot,'ScreenSize');
w=min(950,max(670,monitor(3)-48)); h=min(925,max(570,monitor(4)-100));
pos=[monitor(1)+floor((monitor(3)-w)/2) monitor(2)+floor((monitor(4)-h)/2) w h];
dlg=uifigure('Name','CoralCT  |  Core mapping preview','Visible','off',...
    'Position',pos,'Color',paper,'WindowStyle','modal','CloseRequestFcn',@cancel);
cleanup=onCleanup(@()coralMapCloseDialog(dlg));
grid=uigridlayout(dlg,[6 3],'ColumnWidth',{'1x','1x',192},...
    'RowHeight',{38,30,'1x','1x','1x',40},'Padding',[14 10 14 10],...
    'ColumnSpacing',9,'RowSpacing',6,'BackgroundColor',paper);
controls=bar(grid,1,{72,'1x',90,'1x',146,'1.5x'},paper);
label(controls,1,1,'Width (mm)',12,ink,'bold');
widthIn=number(controls,2,initial(1),[0.1 20],0.1);
label(controls,1,3,'Std. dev. (mm)',12,ink,'bold');
sigmaIn=number(controls,4,initial(2),[0.1 20],0.1);
button(controls,5,'Reset to preset',@reset,pale,ink);
kernelText=label(controls,1,6,'',12,accent,'bold');
kernelText.HorizontalAlignment='right';
rawBar=bar(grid,2,{'1x',96},paper,1);
label(rawBar,1,1,'Raw CT',15,ink,'bold');
outline=uicheckbox(rawBar,'Text','Outline','Value',false,'FontSize',13,...
    'FontColor',ink,'ValueChangedFcn',@refresh);
place(outline,1,2);
mode=uidropdown(grid,'Items',{'Mapped CT','Binary mask','Filtered CT'},...
    'FontSize',14,'FontWeight','bold','FontColor',ink,'BackgroundColor',sky,...
    'ValueChangedFcn',@refresh);
place(mode,2,2);
label(grid,2,3,'Slice from top',14,ink,'bold');
rawImage=cell(1,3); mappedImage=cell(1,3); slice=cell(1,3);
depth=cell(1,3); areaText=cell(1,3); change=cell(1,3);
indices=1+round((layers-1)*[0.15 0.50 0.85]);
for i=1:3
    rawImage{i}=picture(grid,i+2,1);
    mappedImage{i}=picture(grid,i+2,2);
    side=uigridlayout(grid,[5 2],'ColumnWidth',{'1x','1x'},...
        'RowHeight',{26,20,'1x',22,20},'Padding',[10 6 10 6],...
        'ColumnSpacing',6,'RowSpacing',1,'BackgroundColor',sky);
    place(side,i+2,3);
    slice{i}=number(side,1,indices(i),[1 max(2,layers)],1);
    slice{i}.RoundFractionalValues='on';
    if layers==1, slice{i}.Enable='off'; end
    label(side,1,2,sprintf('of %d',layers),12,ink,'normal');
    depth{i}=label(side,2,[1 2],'',12,ink,'normal');
    areaText{i}=label(side,4,[1 2],'',14,ink,'bold');
    change{i}=label(side,5,[1 2],'',12,accent,'normal');
end
footer=bar(grid,6,{'1x',82,110},paper);
status=label(footer,1,1,'',12,ink,'normal');
status.WordWrap='on';
button(footer,2,'Cancel',@cancel,pale,ink);
applyButton=button(footer,3,'Apply',@accept,accent,[1 1 1]);
applyButton.Enable='off';
refresh();
dlg.Visible='on';
uiwait(dlg);

    function g=bar(parent,row,columns,color,col)
        if nargin<5, col=[1 3]; end
        g=uigridlayout(parent,[1 numel(columns)],'ColumnWidth',columns,...
            'RowHeight',{'1x'},'Padding',[0 1 0 1],'ColumnSpacing',7,'BackgroundColor',color);
        place(g,row,col);
    end
    function place(obj,row,col)
        obj.Layout.Row=row; obj.Layout.Column=col;
    end
    function item=label(parent,row,col,caption,sz,color,weight)
        item=uilabel(parent,'Text',caption,'FontSize',sz,'FontColor',color,'FontWeight',weight);
        place(item,row,col);
    end
    function item=number(parent,col,value,limits,step)
        item=uispinner(parent,'Value',value,'Limits',limits,'Step',step,...
            'FontSize',13,'ValueChangedFcn',@refresh);
        place(item,1,col);
    end
    function item=button(parent,col,caption,callback,bg,fg)
        item=uibutton(parent,'Text',caption,'ButtonPushedFcn',callback,...
            'BackgroundColor',bg,'FontColor',fg,'FontSize',13,'FontWeight','bold');
        place(item,1,col);
    end
    function item=picture(parent,row,col)
        frame=uigridlayout(parent,[1 1],'Padding',[2 2 2 2],'BackgroundColor',navy);
        place(frame,row,col);
        item=uiimage(frame,'ScaleMethod','fit');
    end
    function values=readControls()
        values=[widthIn.Value sigmaIn.Value slice{1}.Value slice{2}.Value slice{3}.Value];
    end
    function refresh(varargin)
        if busy || ~isgraphics(dlg), return, end
        busy=true;
        previous=rng; restore=onCleanup(@()rng(previous));
        displayed=[]; applyButton.Enable='off';
        status.FontColor=ink; status.Text='Updating three axial slices...';
        drawnow nocallbacks
        try
            values=readControls(); mm=values(1:2);
            kernel=coralMapKernel(genus,dx,mm);
            kernelText.Text=sprintf('%d x %d pixels',size(kernel,1),size(kernel,2));
            for j=1:3
                n=values(2+j);
                key=[mm n];
                if isempty(cache{j}) || ~isequal(cache{j}.key,key)
                    plane=X(:,:,layers+1-n);
                    [mask,~,smooth]=coralMapSlice(plane,kernel,regional);
                    a=nnz(mask)*dx^2;
                    if isequal(mm,preset)
                        baseArea(n)=a;
                    elseif isnan(baseArea(n))
                        baseline=coralMapSlice(plane,baseKernel,regional);
                        baseArea(n)=nnz(baseline)*dx^2;
                    end
                    cache{j}=struct('key',key,'raw',grayPlane(plane),'filtered',grayPlane(smooth),...
                        'mask',flipud(mask.'),'area',a);
                end
                sample=cache{j};
                left=repmat(sample.raw,1,1,3);
                if outline.Value
                    left=paint(left,bwperim(sample.mask),[45 245 207]);
                end
                switch mode.Value
                    case 'Mapped CT'
                        right=paint(repmat(sample.raw,1,1,3),~sample.mask,[9 43 87]);
                    case 'Binary mask'
                        right=repmat(uint8(sample.mask)*255,1,1,3);
                    case 'Filtered CT'
                        right=repmat(sample.filtered,1,1,3);
                end
                rawImage{j}.ImageSource=left;
                mappedImage{j}.ImageSource=right;
                depth{j}.Text=sprintf('Depth %.2f mm',(n-1)*dz);
                areaText{j}.Text=sprintf('%.1f mm^2 retained',sample.area);
                change{j}.Text=sprintf('%+.1f mm^2 vs preset',sample.area-baseArea(n));
            end
            switch mode.Value
                case 'Mapped CT'
                    hint='Blue is excluded. Check that internal pores stay in and outer air stays out.';
                case 'Binary mask'
                    hint='White is included in the core volume. Black is excluded.';
                case 'Filtered CT'
                    hint='Smoothing defines the mask. Density uses the original CT values.';
            end
            status.Text=sprintf('%s\nPreset for %s    %g mm wide, %g mm standard deviation.',...
                hint,char(genus),preset(1),preset(2));
            displayed=values;
            applyButton.Enable='on';
        catch err
            status.FontColor=[0.70 0.16 0.09];
            status.Text='Preview failed. Try the preset or cancel to keep the current filter.';
            if startsWith(err.identifier,'CoralCT:'), status.Text=err.message; end
            kernelText.Text='No preview';
            for j=1:3
                rawImage{j}.ImageSource=''; mappedImage{j}.ImageSource='';
                depth{j}.Text=''; areaText{j}.Text=''; change{j}.Text='';
            end
        end
        busy=false;
    end
    function pixels=grayPlane(data)
        pixels=uint8((double(flipud(data.'))+1000)*(255/3500));
    end
    function rgb=paint(rgb,mark,color)
        for channel=1:3
            layer=rgb(:,:,channel);
            layer(mark)=color(channel);
            rgb(:,:,channel)=layer;
        end
    end
    function reset(~,~)
        widthIn.Value=preset(1); sigmaIn.Value=preset(2);
        refresh();
    end
    function accept(~,~)
        if busy, return, end
        if ~isequal(displayed,readControls()), refresh(); return, end
        chosen=displayed(1:2); applied=true;
        coralMapCloseDialog(dlg);
    end
    function cancel(~,~)
        coralMapCloseDialog(dlg);
    end
end

function coralMapCloseDialog(fig)
if isgraphics(fig), delete(fig), end
end

function loc = coralPeakLocations(profile)
% Unconstrained local maxima for a single filtered CT or X-ray column.
% Keep the first pixel of a flat maximum. NaN separates independent runs.
% Positive infinity counts even at an endpoint. No extra toolbox required.
p=profile(:);
first=[1; find(p(2:end)~=p(1:end-1))+1];
v=p(first);
mid=v(2:end-1);
above=mid>v(1:end-2) & mid>v(3:end) & isfinite(mid);
peaks=p==Inf;
peaks(first(find(above)+1))=true;
loc=find(peaks);
end
