clear all
close all

%INVERSE DYNAMICS
[filename, path] = uigetfile('wn1_inverse_dynamics.sto');
momentData = readtable(filename, 'FileType', 'text', ReadVariableNames=true, VariableNamingRule='preserve');
mheaders = momentData.Properties.VariableNames;

%using kin start and end., previously found via the kinematic data
kinStart = [58, 206, 356];
kinEnd = [206, 356, 505];

s_kinStart = [68, 228, 389];
s_kinEnd = [228, 389, 546];

ind1 = find(mheaders=="time");
momentTime1 = (momentData{kinStart(1):kinEnd(1),ind1});
momentTime1 =  momentTime1+ 0.0248; %applying phase shift
momentTime2 = (momentData{kinStart(2):kinEnd(2),ind1});
momentTime2 = momentTime2+ 0.0248;
momentTime3 = (momentData{kinStart(3):kinEnd(3),ind1});
momentTime3 = momentTime3+ 0.0248;

gaitMin1 = min(momentTime1);
gaitMax1 = max(momentTime1);
normTime1 = (momentTime1-gaitMin1)./(gaitMax1-gaitMin1);
gaitPercent1 = normTime1.*100;
momentTime1 = gaitPercent1;

gaitMin2 = min(momentTime2);
gaitMax2 = max(momentTime2);
normTime2 = (momentTime2-gaitMin2)./(gaitMax2-gaitMin2);
gaitPercent2 = normTime2.*100;
momentTime2 = gaitPercent2;
 
gaitMin3 = min(momentTime3);
gaitMax3 = max(momentTime3);
normTime3 = (momentTime3-gaitMin3)./(gaitMax3-gaitMin3);
gaitPercent3 = normTime3.*100;
momentTime3 = gaitPercent3;

ind = (mheaders=="ankle_angle_r_moment");
ankleMoment1=(momentData{kinStart(1):kinEnd(1),ind});
ankleMoment2=(momentData{kinStart(2):kinEnd(2),ind});
ankleMoment3=(momentData{kinStart(3):kinEnd(3),ind});

ind2 = (mheaders=="knee_angle_r_moment");
kneeMoment1=(momentData{kinStart(1):kinEnd(1),ind2});
kneeMoment2=(momentData{kinStart(2):kinEnd(2),ind2});
kneeMoment3=(momentData{kinStart(3):kinEnd(3),ind2});

ind3 = (mheaders=="hip_flexion_r_moment");
hipMoment = (momentData{1:end,ind3});
hipMoment1=(momentData{kinStart(1):kinEnd(1),ind3});
hipMoment2=(momentData{kinStart(2):kinEnd(2),ind3});
hipMoment3=(momentData{kinStart(3):kinEnd(3),ind3});

%Averages
%Ankle moment times
all_1=[length(momentTime1),length(momentTime2),length(momentTime3)];
minAll1 = min(all_1);
V2 = [momentTime1(1:minAll1), momentTime2(1:minAll1), momentTime3(1:minAll1)];
timeAvg = mean(V2, 2);

%Ankle moment trials 1-3
all_1=[length(ankleMoment1),length(ankleMoment2),length(ankleMoment3)];
minAll1 = min(all_1);
V2 = [ankleMoment1(1:minAll1), ankleMoment2(1:minAll1), ankleMoment3(1:minAll1)];
ankleMomentAvg = mean(V2, 2);

all_1=[length(kneeMoment1),length(kneeMoment2),length(kneeMoment3)];
minAll1 = min(all_1);
V2 = [kneeMoment1(1:minAll1), kneeMoment2(1:minAll1), kneeMoment3(1:minAll1)];
kneeMomentAvg = mean(V2, 2);

all_1=[length(hipMoment1),length(hipMoment2),length(hipMoment3)];
minAll1 = min(all_1);
V2 = [hipMoment1(1:minAll1), hipMoment2(1:minAll1), hipMoment3(1:minAll1)];
hipMomentAvg = mean(V2, 2);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%STIFF KNEE CONDITION
[filename, path] = uigetfile('sk1_inverse_dynamics.sto');
s_momentData = readtable(filename, 'FileType', 'text', ReadVariableNames=true, VariableNamingRule='preserve');
s_mheaders = s_momentData.Properties.VariableNames;

s_ind1 = find(s_mheaders=="time");
s_momentTime1 = (s_momentData{s_kinStart(1):s_kinEnd(1),s_ind1});
s_momentTime1 =  s_momentTime1+ 0.0248; %applying phase shift
s_momentTime2 = (s_momentData{s_kinStart(2):s_kinEnd(2),s_ind1});
s_momentTime2 = s_momentTime2+ 0.0248;
s_momentTime3 = (s_momentData{s_kinStart(3):s_kinEnd(3),s_ind1});
s_momentTime3 = s_momentTime3+ 0.0248;

s_gaitMin1 = min(s_momentTime1);
s_gaitMax1 = max(s_momentTime1);
s_normTime1 = (s_momentTime1-s_gaitMin1)./(s_gaitMax1-s_gaitMin1);
s_gaitPercent1 = s_normTime1.*100;
s_momentTime1 = s_gaitPercent1;

s_gaitMin2 = min(s_momentTime2);
s_gaitMax2 = max(s_momentTime2);
s_normTime2 = (s_momentTime2-s_gaitMin2)./(s_gaitMax2-s_gaitMin2);
s_gaitPercent2 = s_normTime2.*100;
s_momentTime2 = s_gaitPercent2;
 
s_gaitMin3 = min(s_momentTime3);
s_gaitMax3 = max(s_momentTime3);
s_normTime3 = (s_momentTime3-s_gaitMin3)./(s_gaitMax3-s_gaitMin3);
s_gaitPercent3 = s_normTime3.*100;
s_momentTime3 = s_gaitPercent3;

s_ind = (s_mheaders=="ankle_angle_r_moment");
s_ankleMoment1=(s_momentData{s_kinStart(1):s_kinEnd(1),s_ind});
s_ankleMoment2=(s_momentData{s_kinStart(2):s_kinEnd(2),s_ind});
s_ankleMoment3=(s_momentData{s_kinStart(3):s_kinEnd(3),s_ind});

s_ind2 = (s_mheaders=="knee_angle_r_moment");
s_kneeMoment1=(s_momentData{s_kinStart(1):s_kinEnd(1),s_ind2});
s_kneeMoment2=(s_momentData{s_kinStart(2):s_kinEnd(2),s_ind2});
s_kneeMoment3=(s_momentData{s_kinStart(3):s_kinEnd(3),s_ind2});

s_ind3 = (s_mheaders=="hip_flexion_r_moment");
s_hipMoment = (s_momentData{1:end,s_ind3});
s_hipMoment1=(s_momentData{s_kinStart(1):s_kinEnd(1),s_ind3});
s_hipMoment2=(s_momentData{s_kinStart(2):s_kinEnd(2),s_ind3});
s_hipMoment3=(s_momentData{s_kinStart(3):s_kinEnd(3),s_ind3});

%Averages
%Ankle moment times
s_all_1=[length(s_momentTime1),length(s_momentTime2),length(s_momentTime3)];
s_minAll1 = min(s_all_1);
s_V2 = [s_momentTime1(1:s_minAll1), s_momentTime2(1:s_minAll1), s_momentTime3(1:s_minAll1)];
s_timeAvg = mean(s_V2, 2);

%Ankle moment trials 1-3
s_all_1=[length(s_ankleMoment1),length(s_ankleMoment2),length(s_ankleMoment3)];
s_minAll1 = min(s_all_1);
s_V2 = [s_ankleMoment1(1:s_minAll1), s_ankleMoment2(1:s_minAll1), s_ankleMoment3(1:s_minAll1)];
s_ankleMomentAvg = mean(s_V2, 2);

s_all_1=[length(s_kneeMoment1),length(s_kneeMoment2),length(s_kneeMoment3)];
s_minAll1 = min(s_all_1);
s_V2 = [s_kneeMoment1(1:s_minAll1), s_kneeMoment2(1:s_minAll1), s_kneeMoment3(1:s_minAll1)];
s_kneeMomentAvg = mean(s_V2, 2);

s_all_1=[length(s_hipMoment1),length(s_hipMoment2),length(s_hipMoment3)];
s_minAll1 = min(s_all_1);
s_V2 = [s_hipMoment1(1:s_minAll1), s_hipMoment2(1:s_minAll1), s_hipMoment3(1:s_minAll1)];
s_hipMomentAvg = mean(s_V2, 2);


figure
subplot(3,1,1)
title("Joint Moments: Left Leg")
plot(gaitPercent1,ankleMoment1,'Color','r','LineStyle',':')
hold on
plot(gaitPercent2,ankleMoment2,'Color','r','LineStyle',':')
plot(gaitPercent3,ankleMoment3,'Color','r','LineStyle',':')
plot(timeAvg,ankleMomentAvg,'Color','r','LineWidth',2)
plot(s_gaitPercent1,s_ankleMoment1,'Color','b','LineStyle',':')
plot(s_gaitPercent2,s_ankleMoment2,'Color','b','LineStyle',':')
plot(s_gaitPercent3,s_ankleMoment3,'Color','b','LineStyle',':')
plot(s_timeAvg,s_ankleMomentAvg,'Color','b','LineWidth',2)
legend('WN1','WN2','WN3','WN Avg', 'CSK1','CSK2','CSK3','CSK Avg')
title("Ankle Moments: Walking Normal (WN) & Contralateral Stiff Knee Walking (CSK)")
grid on
xlabel("Gait Cycle (%)")
ylabel("Ankle Moment (Nm)")

subplot(3,1,2)
plot(gaitPercent1,kneeMoment1,'Color','r','LineStyle',':')
grid on
hold on
plot(gaitPercent2,kneeMoment2,'Color','r','LineStyle',':')
plot(gaitPercent3,kneeMoment3,'Color','r','LineStyle',':')
plot(timeAvg,kneeMomentAvg,'Color','r','LineWidth',2)
plot(s_gaitPercent1,s_kneeMoment1,'Color','b','LineStyle',':')
plot(s_gaitPercent2,s_kneeMoment2,'Color','b','LineStyle',':')
plot(s_gaitPercent3,s_kneeMoment3,'Color','b','LineStyle',':')
plot(s_timeAvg,s_kneeMomentAvg,'Color','b','LineWidth',2)
legend('WN1','WN2','WN3','WN Avg', 'CSK1','CSK2','CSK3','CSK Avg')
title("Knee Moments: Walking Normal (WN) & Contralateral Stiff Knee Walking (CSK)")
grid on
xlabel("Gait Cycle (%)")
ylabel("Knee Moment (Nm)")

subplot(3,1,3)
plot(momentTime1,hipMoment1,'Color','r','LineStyle',':')
hold on
plot(momentTime2,hipMoment2,'Color','r','LineStyle',':')
plot(momentTime3,hipMoment3,'Color','r','LineStyle',':')
plot(timeAvg,hipMomentAvg,'Color','r','LineWidth',2)
grid on
plot(s_gaitPercent1,s_hipMoment1,'Color','b','LineStyle',':')
plot(s_gaitPercent2,s_hipMoment2,'Color','b','LineStyle',':')
plot(s_gaitPercent3,s_hipMoment3,'Color','b','LineStyle',':')
plot(s_timeAvg,s_hipMomentAvg,'Color','b','LineWidth',2)
grid on
title("Hip Moments: Walking Normal (WN) & Contralateral Stiff Knee Walking (CSK)")
legend('WN1','WN2','WN3','WN Avg', 'CSK1','CSK2','CSK3','CSK Avg')
xlabel("Gait Cycle (%)")
ylabel("Hip Moment (Nm)")