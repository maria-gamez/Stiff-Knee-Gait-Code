clear all
close all
%Read in the .trc file
[filename, path] = uigetfile('*.sto');
data = readtable(filename, 'FileType', 'text', ReadVariableNames=true, VariableNamingRule='preserve');
headers = data.Properties.VariableNames;

%defining variables
ind = find(headers=="time");
time = (data{1:end,ind});

ind = (headers=="marker_error_RMS");
RMS = (data{1:end,ind});

%Read in the .trc file
[filename, path] = uigetfile('*.sto');
data = readtable(filename, 'FileType', 'text', ReadVariableNames=true, VariableNamingRule='preserve');
headers = data.Properties.VariableNames;

%defining variables
ind = find(headers=="time");
time = (data{1:end,ind});

ind = (headers=="marker_error_RMS");
RMS2 = (data{1:end,ind});

figure1 = figure
axes1 = axes('Parent',figure1);
box(axes1,'on');
set(axes1,'TickLabelInterpreter','none','YTick',[1 2],'YTickLabel',...
    {'WN1','SK1'});
boxplot([RMS, RMS2])
title("RMS Across Marker Trials: WN1 & SK1")
ylabel("RMS (m)")
grid on