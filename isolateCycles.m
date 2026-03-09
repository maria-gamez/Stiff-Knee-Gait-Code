clear all 
close all

%this code will isolate the different gait cycles throughout the entire
%duration
%Define joint angles using inverse kinematics
[filename, path] = uigetfile('inversekinematicswn1.mot');
kinematicData = readtable(filename, 'FileType', 'text', ReadVariableNames=true, VariableNamingRule='preserve');
headers = kinematicData.Properties.VariableNames;

ind = find(headers=="time");
time = (kinematicData{1:end,ind});

ind = find(headers=="ankle_angle_r");
ankle_angle_r = (kinematicData{1:end,ind});
ind = find(headers=="ankle_angle_l");
ankle_angle_l = (kinematicData{1:end,ind});

ind = find(headers=="knee_angle_l");
knee_angle_l = (kinematicData{1:end,ind});
ind = find(headers=="knee_angle_r");
knee_angle_r = (kinematicData{1:end,ind});

ind = find(headers=="hip_flexion_l");
hip_angle_l = (kinematicData{1:end,ind});
ind = find(headers=="hip_flexion_r");
hip_angle_r = (kinematicData{1:end,ind});

%define forces using GRF/COP data
[filename, path] = uigetfile('MPOR01_wn1_forces_COP_filtered.mot');
GRFData = readtable(filename, 'FileType', 'text', ReadVariableNames=true, VariableNamingRule='preserve');
headers2 = GRFData.Properties.VariableNames;

%define GRFs
ind = find(headers2=="time");
GRFtime = (GRFData{1:end,ind});

%first forceplate: LEFT
ind = find(headers2=="ground_force_1_vy");
GRFy1 = (GRFData{1:end,ind});

%second forceplate: RIGHT
ind = find(headers2=="ground_force_2_vy");
GRFy2 = (GRFData{1:end,ind});

%find the GRFy peaks for loading response
[pks,locs] = findpeaks(GRFy1,'MinPeakProminence', 5);
peaks1 = [locs,pks];

%mins to determine heel strike indices when GRFy1 >= 20 N
locs2 = islocalmin(GRFy1, 'MinSeparation',0.02*length(GRFy1),'MinProminence',1);
locs3 = locs2 & GRFy1 < 5;
step = find(locs3);
threshold = 20;

%finding the heel strikes when at least 20N
next20 = nan(size(step));
for i = 1:numel(step)
    i0 = step(i);
    jrel = find(GRFy1(i0:end) >= threshold, 1, 'first');
    if ~isempty(jrel)
        next20(i) = i0 + jrel - 1;
    end
end
next20(2)=[]; %removes duplicates
next20(7)=[];

%midstance min
locs4=islocalmin(GRFy1,'MinSeparation',0.03*length(GRFy1));
locs5=locs4 & GRFy1 >= 600;

heelTime = GRFtime(next20); %includes heel strike and toe off
footFlatheelOff=GRFtime(locs); %includes foot flat and heel off
heelStrikeTime = heelTime; %first cycle
%heelStrikeTime = heelTime(1:2:end);

footFlatTime = footFlatheelOff(1:2:end);
midstanceTime = GRFtime(locs5);
heelOffTime = footFlatheelOff(2:2:end);
toeOffTime = heelTime(1:2:end);

%defining new time values for joint kinematics using phase shift value
% newTime = time-phaseShift;
%Plot start to end time: Visual phase shift in GRF data
%Before phase shift correction:
GRFlr = footFlatTime(2);
kinLR = 1.316; %approximated first knee flexion peak visually
phaseShift = kinLR-GRFlr;


%defining new time values for joint kinematics using phase shift value
newTime = time-phaseShift;


%Defining one gait cycle to analyze heel strike to next heel strike defined
%by ~20N
startTimes = heelStrikeTime(1:2:end);
endTimes = heelStrikeTime(2:2:end);

for i=1:3
       ind(i) = find(GRFtime==startTimes(i)); %index of start time in GRFtime
       ind2(i) = find(GRFtime==endTimes(i)); %index of end time in GRFtime
end

%Gait Percentage Normalization for kinetic data: LEFT
%first gait cycle
gaitRange1 = GRFtime(ind(1):ind2(1)); %Times in terms of GRF frequency
GRFvals1 =  GRFy1(ind(1):ind2(1)); %corresponding values for vertical GRF data
gaitMin1 = min(gaitRange1);
gaitMax1 = max(gaitRange1);
normTime1 = (GRFtime-gaitMin1)./(gaitMax1-gaitMin1);
gaitPercent1 = normTime1.*100;

%second gait cycle
gaitRange122 = GRFtime(ind(2):ind2(2)); %Times in terms of GRF frequency
GRFvals122 =  GRFy1(ind(2):ind2(2)); %corresponding values for vertical GRF data
gaitMin122 = min(gaitRange122);
gaitMax122 = max(gaitRange122);
normTime22 = (GRFtime-gaitMin122)./(gaitMax122-gaitMin122);
gaitPercent222 = normTime22.*100;

%third gait cycle
gaitRange123 = GRFtime(ind(3):ind2(3)); %Times in terms of GRF frequency
GRFvals123 =  GRFy1(ind(3):ind2(3)); %corresponding values for vertical GRF data
gaitMin123 = min(gaitRange123);
gaitMax123 = max(gaitRange123);
normTime23 = (GRFtime-gaitMin123)./(gaitMax123-gaitMin123);
gaitPercent223 = normTime23.*100;

%Gait Percentage Normalization for kinematic data: LEFT
[~,kinStart(1)]=min(abs(newTime-gaitMin1));
theStart(1) = kinStart(1);
[~,kinEnd(1)]=min(abs(newTime-gaitMax1));
theEnd(1) = kinEnd(1); 

%2nd gait cycle
[~,kinStart(2)]=min(abs(newTime-gaitMin122));
theStart(2)= kinStart(2);
[~,kinEnd(2)]=min(abs(newTime-gaitMax122));
theEnd(2) = kinEnd(2); 

%3rd gait cycle
[~,kinStart(3)]=min(abs(newTime-gaitMin123));
theStart(3)= kinStart(3);
[~,kinEnd(3)]=min(abs(newTime-gaitMax123));
theEnd(3) = kinEnd(3); 

%1st gait cycle
matchTime = newTime(theStart:theEnd);
gaitMin2 = min(matchTime);
gaitMax2 = max(matchTime);
normTime2 = (newTime-gaitMin2)./(gaitMax2-gaitMin2);
gaitPercent2 = normTime2.*100;

%2nd gait cycle 
matchTime22 = newTime(theStart(2):theEnd(2));
gaitMin222 = min(matchTime22);
gaitMax222 = max(matchTime22);
normTime222 = (newTime-gaitMin222)./(gaitMax222-gaitMin222);
gaitPercent222 = (normTime222.*100);

%3rd gait cycle
matchTime23 = newTime(theStart(3):theEnd(3));
gaitMin223 = min(matchTime23);
gaitMax223 = max(matchTime23);
normTime223 = (newTime-gaitMin223)./(gaitMax223-gaitMin223);
gaitPercent223 = (normTime223.*100);

%AVERAGE of 3 gait cycles: Ankle
%check lengths, find x and y averages
one = (gaitPercent2(kinStart(1):kinEnd(1)));
two =(gaitPercent222(kinStart(2):kinEnd(2)));
three = (gaitPercent223(kinStart(3):kinEnd(3)));
all=[length(one),length(two),length(three)];
minAll = min(all);

V = [one(1:minAll), two(1:minAll), three(1:minAll)];
xavg = mean(V, 2);

one1 = (ankle_angle_l(kinStart(1):kinEnd(1)));
two2 =(ankle_angle_l(kinStart(2):kinEnd(2)));
three3 = (ankle_angle_l(kinStart(3):kinEnd(3)));
all2=[length(one1),length(two2),length(three3)];
minAll2 = min(all2);

V2 = [one1(1:minAll2), two2(1:minAll2), three3(1:minAll2)];
ankavg = mean(V2, 2);

%AVERAGE of 3 gait cycles: Knee
%check lengths, find x and y averages
one1 = (knee_angle_l(kinStart(1):kinEnd(1)));
two2 =(knee_angle_l(kinStart(2):kinEnd(2)));
three3 = (knee_angle_l(kinStart(3):kinEnd(3)));
all2=[length(one1),length(two2),length(three3)];
minAll2 = min(all2);

V2 = [one1(1:minAll2), two2(1:minAll2), three3(1:minAll2)];
kneeavg = mean(V2, 2);

%AVERAGE of 3 gait cycles: Hip
%check lengths, find x and y averages
one1 = (hip_angle_l(kinStart(1):kinEnd(1)));
two2 =(hip_angle_l(kinStart(2):kinEnd(2)));
three3 = (hip_angle_l(kinStart(3):kinEnd(3)));
all2=[length(one1),length(two2),length(three3)];
minAll2 = min(all2);

V2 = [one1(1:minAll2), two2(1:minAll2), three3(1:minAll2)];
hipavg = mean(V2, 2); 

figure
subplot(2,1,1)
plot(gaitRange1,GRFvals1, "Color","black", "LineWidth",2)
title("Phase Shift (s) in Kinetic Data After Filtering = ", phaseShift)
yyaxis left
ylabel("Vertical GRF (N)")
xlabel("Time (s)")
hold on
x1= xline(footFlatTime(2),'--','Kinetic LR','Color','black','LabelHorizontalAlignment','center','LabelVerticalAlignment','middle');

yyaxis right
plot(time(kinStart(1):kinEnd(1)),knee_angle_l(kinStart(1):kinEnd(1)),"Color","#FFA500", "LineWidth",2)
xline(1.316,"--", "Kinematic LR","Color","#FFA500",'LabelHorizontalAlignment','center','LabelVerticalAlignment','middle')
ylabel("Joint Angle (degrees)")
yline(0,"--")
grid on

%Plotting to show corrected phase shift
subplot(2,1,2)
plot(gaitRange1,GRFvals1, "Color","black", "LineWidth",2)
title("Applied Phase Shift Correction")
yyaxis left
ylabel("Vertical GRF (N)")
xlabel("Time (s)")
hold on

yyaxis right
plot(newTime(kinStart(1):kinEnd(1)),knee_angle_l(kinStart(1):kinEnd(1)),"Color","#FFA500", "LineWidth",2)
xline(GRFlr,"--", "Aligned LR",'LabelHorizontalAlignment','center','LabelVerticalAlignment','middle')
ylabel("Joint Angle (degrees)")
yline(0,"--")

grid on

% figure
% subplot(3,1,1)
% plot(gaitPercent2(kinStart(1):kinEnd(1)),ankle_angle_l(kinStart(1):kinEnd(1)),'Color','g','LineWidth',2)
% title("Joint Kinematics")
% ylabel("Ankle Angle")
% xlabel("Gait Cycle (%)")
% hold on
% grid on
% 
% subplot(3,1,2)
% plot(gaitPercent2(kinStart(1):kinEnd(1)),knee_angle_l(kinStart(1):kinEnd(1)), 'Color','r','LineWidth',2)
% ylabel("Knee Angle")
% xlabel("Gait Cycle (%)")
% grid on
% 
% subplot(3,1,3)
% plot(gaitPercent2(kinStart(1):kinEnd(1)),hip_angle_l(kinStart(1):kinEnd(1)),'Color','m','LineWidth',2)
% ylabel("Hip Angle")
% xlabel("Gait Cycle (%)")
% grid on

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% %Stiff Knee Condition

% %Define joint angles using inverse kinematics
[filename, path] = uigetfile('inversekinematicsSK1.mot');
s_kinematicData = readtable(filename, 'FileType', 'text', ReadVariableNames=true, VariableNamingRule='preserve');
s_headers = s_kinematicData.Properties.VariableNames;

ind = find(headers=="time");
s_time = (s_kinematicData{1:end,ind});

ind = find(headers=="ankle_angle_l");
s_ankle_angle_l = (s_kinematicData{1:end,ind});

ind = find(headers=="knee_angle_l");
s_knee_angle_l = (s_kinematicData{1:end,ind});

ind = find(headers=="hip_flexion_l");
s_hip_angle_l = (s_kinematicData{1:end,ind});

ind = find(headers=="ankle_angle_l");
ankle_angle_l = (kinematicData{1:end,ind});

%define forces using GRF/COP data
[filename, path] = uigetfile('MPOR01_sk1_forces_COP_filtered.mot');
s_GRFData = readtable(filename, 'FileType', 'text', ReadVariableNames=true, VariableNamingRule='preserve');
s_headers2 = s_GRFData.Properties.VariableNames;

%define GRFs
ind = find(headers2=="time");
s_GRFtime = (s_GRFData{1:end,ind});

%first forceplate
ind = find(headers2=="ground_force_1_vy");
s_GRFy1 = (s_GRFData{1:end,ind});

%second forceplate
ind = find(headers2=="ground_force_2_vy");
s_GRFy2 = (s_GRFData{1:end,ind});

%find the GRFy peaks for loading response
[s_pks,s_locs] = findpeaks(s_GRFy1,'MinPeakProminence', 5);
s_peaks1 = [s_locs,s_pks];

%mins to determine heel strike indices when GRFy1 >= 20 N
s_locs2 = islocalmin(s_GRFy1, 'MinSeparation',0.02*length(s_GRFy1),'MinProminence',1);
s_locs3 = s_locs2 & s_GRFy1 < 5;
s_step = find(s_locs3);
s_threshold = 20;

%finding the heel strikes when at least 20N
s_next20 = nan(size(s_step));
for i = 1:numel(s_step)
    s_i0 = s_step(i);
    s_jrel = find(s_GRFy1(s_i0:end) >= s_threshold, 1, 'first');
    if ~isempty(s_jrel)
        s_next20(i) = s_i0 + s_jrel - 1;
    end
end
s_next20(2)=[]; %removes duplicates
s_next20(7)=[];

%midstance min
s_locs4=islocalmin(s_GRFy1,'MinSeparation',0.03*length(s_GRFy1));
s_locs5=s_locs4 & s_GRFy1 >= 600;

s_heelTime = s_GRFtime(s_next20); %includes heel strike and toe off
s_footFlatheelOff=s_GRFtime(s_locs); %includes foot flat and heel off
s_heelStrikeTime = s_heelTime; %first cycle
%heelStrikeTime = heelTime(1:2:end);

s_footFlatTime = s_footFlatheelOff(1:2:end);
s_midstanceTime = s_GRFtime(s_locs5);
s_heelOffTime = s_footFlatheelOff(2:2:end);
s_toeOffTime = s_heelTime(1:2:end);

%Defining one gait cycle to analyze heel strike to next heel strike defined
%by ~20N
s_startTimes = s_heelStrikeTime(1:2:end);
s_endTimes = s_heelStrikeTime(2:2:end);

for i=1:3
       s_ind(i) = find(s_GRFtime==s_startTimes(i)); %index of start time in GRFtime
       s_ind2(i) = find(s_GRFtime==s_endTimes(i)); %index of end time in GRFtime
end

%Gait Percentage Normalization for kinetic data: LEFT
%first gait cycle
s_gaitRange1 = s_GRFtime(s_ind(1):s_ind2(1)); %Times in terms of GRF frequency
s_GRFvals1 =  s_GRFy1(s_ind(1):s_ind2(1)); %corresponding values for vertical GRF data
s_gaitMin1 = min(s_gaitRange1);
s_gaitMax1 = max(s_gaitRange1);
s_normTime1 = (s_GRFtime-s_gaitMin1)./(s_gaitMax1-s_gaitMin1);
s_gaitPercent1 = s_normTime1.*100;

%second gait cycle
s_gaitRange122 = s_GRFtime(s_ind(2):s_ind2(2)); %Times in terms of GRF frequency
s_GRFvals122 =  s_GRFy1(s_ind(2):s_ind2(2)); %corresponding values for vertical GRF data
s_gaitMin122 = min(s_gaitRange122);
s_gaitMax122 = max(s_gaitRange122);
s_normTime22 = (s_GRFtime-s_gaitMin122)./(s_gaitMax122-s_gaitMin122);
s_gaitPercent222 = s_normTime22.*100;

%third gait cycle
s_gaitRange123 = s_GRFtime(s_ind(3):s_ind2(3)); %Times in terms of GRF frequency
s_GRFvals123 =  s_GRFy1(s_ind(3):s_ind2(3)); %corresponding values for vertical GRF data
s_gaitMin123 = min(s_gaitRange123);
s_gaitMax123 = max(s_gaitRange123);
s_normTime23 = (s_GRFtime-s_gaitMin123)./(s_gaitMax123-s_gaitMin123);
s_gaitPercent223 = s_normTime23.*100;

%defining new time values for joint kinematics using phase shift value
s_newTime = s_time-phaseShift;

%Gait Percentage Normalization for kinematic data: LEFT
[~,s_kinStart(1)]=min(abs(s_newTime-s_gaitMin1));
s_theStart(1) = s_kinStart(1);
[~,s_kinEnd(1)]=min(abs(s_newTime-s_gaitMax1));
s_theEnd(1) = s_kinEnd(1); 

%2nd gait cycle
[~,s_kinStart(2)]=min(abs(s_newTime-s_gaitMin122));
s_theStart(2)= s_kinStart(2);
[~,s_kinEnd(2)]=min(abs(s_newTime-s_gaitMax122));
s_theEnd(2) = s_kinEnd(2); 

%3rd gait cycle
[~,s_kinStart(3)]=min(abs(s_newTime-s_gaitMin123));
s_theStart(3)= s_kinStart(3);
[~,s_kinEnd(3)]=min(abs(s_newTime-s_gaitMax123));
s_theEnd(3) = s_kinEnd(3); 

%1st gait cycle
s_matchTime = s_newTime(s_theStart:s_theEnd);
s_gaitMin2 = min(s_matchTime);
s_gaitMax2 = max(s_matchTime);
s_normTime2 = (s_newTime-s_gaitMin2)./(s_gaitMax2-s_gaitMin2);
s_gaitPercent2 = s_normTime2.*100;

%2nd gait cycle 
s_matchTime22 = s_newTime(s_theStart(2):s_theEnd(2));
s_gaitMin222 = min(s_matchTime22);
s_gaitMax222 = max(s_matchTime22);
s_normTime222 = (s_newTime-s_gaitMin222)./(s_gaitMax222-s_gaitMin222);
s_gaitPercent222 = (s_normTime222.*100);

%3rd gait cycle
s_matchTime23 = s_newTime(s_theStart(3):s_theEnd(3));
s_gaitMin223 = min(s_matchTime23);
s_gaitMax223 = max(s_matchTime23);
s_normTime223 = (s_newTime-s_gaitMin223)./(s_gaitMax223-s_gaitMin223);
s_gaitPercent223 = (s_normTime223.*100);

%AVERAGE of 3 gait cycles: Ankle
%check lengths, find x and y averages
s_one = (s_gaitPercent2(s_kinStart(1):s_kinEnd(1)));
s_two =(s_gaitPercent222(s_kinStart(2):s_kinEnd(2)));
s_three = (s_gaitPercent223(s_kinStart(3):s_kinEnd(3)));
s_all=[length(s_one),length(s_two),length(s_three)];
s_minAll = min(s_all);

s_V = [s_one(1:s_minAll), s_two(1:s_minAll), s_three(1:s_minAll)];
s_xavg = mean(s_V, 2);

s_one1 = (s_ankle_angle_l(s_kinStart(1):s_kinEnd(1)));
s_two2 =(s_ankle_angle_l(s_kinStart(2):s_kinEnd(2)));
s_three3 = (s_ankle_angle_l(s_kinStart(3):s_kinEnd(3)));
s_all2=[length(s_one1),length(s_two2),length(s_three3)];
s_minAll2 = min(s_all2);

s_V2 = [s_one1(1:s_minAll2), s_two2(1:s_minAll2), s_three3(1:s_minAll2)];
s_ankavg = mean(s_V2, 2);

%AVERAGE of 3 gait cycles: Knee
%check lengths, find x and y averages
s_one1 = (s_knee_angle_l(s_kinStart(1):s_kinEnd(1)));
s_two2 =(s_knee_angle_l(s_kinStart(2):s_kinEnd(2)));
s_three3 = (s_knee_angle_l(s_kinStart(3):s_kinEnd(3)));
s_all2=[length(s_one1),length(s_two2),length(s_three3)];
s_minAll2 = min(s_all2);

s_V2 = [s_one1(1:s_minAll2), s_two2(1:s_minAll2), s_three3(1:s_minAll2)];
s_kneeavg = mean(s_V2, 2);

%AVERAGE of 3 gait cycles: Hip
%check lengths, find x and y averages
s_one1 = (s_hip_angle_l(s_kinStart(1):s_kinEnd(1)));
s_two2 =(s_hip_angle_l(s_kinStart(2):s_kinEnd(2)));
s_three3 = (s_hip_angle_l(s_kinStart(3):s_kinEnd(3)));
s_all2=[length(s_one1),length(s_two2),length(s_three3)];
s_minAll2 = min(s_all2);

s_V2 = [s_one1(1:s_minAll2), s_two2(1:s_minAll2), s_three3(1:s_minAll2)];
s_hipavg = mean(s_V2, 2);

% subplot(4,1,1)
% plot(gaitPercent(ind(1):ind2(1)),GRFy1(ind(1):ind2(1)),'Color','b','LineWidth',2)
% ylabel("Vertical GRF (N)")
% xlabel("Gait Cycle (%)")
% grid on
% hold on

figure
subplot(3,1,1)
plot(gaitPercent2(kinStart(1):kinEnd(1)),ankle_angle_l(kinStart(1):kinEnd(1)),'Color','r','LineWidth',1, 'LineStyle',':')
hold on
plot(gaitPercent222(kinStart(2):kinEnd(2)),ankle_angle_l(kinStart(2):kinEnd(2)),'Color','r','LineWidth',1, 'LineStyle',':')
plot(gaitPercent223(kinStart(3):kinEnd(3)),ankle_angle_l(kinStart(3):kinEnd(3)),'Color','r','LineWidth',1, 'LineStyle',':')
plot(xavg,ankavg, 'Color','r','LineWidth',2)
title("Joint Kinematics")
ylabel("Ankle Angle")
xlabel("Gait Cycle (%)")
hold on
grid on
plot(s_gaitPercent2(s_kinStart(1):s_kinEnd(1)),s_ankle_angle_l(s_kinStart(1):s_kinEnd(1)),'Color','b','LineWidth',1, 'LineStyle',':')
plot(s_gaitPercent222(s_kinStart(2):s_kinEnd(2)),s_ankle_angle_l(s_kinStart(2):s_kinEnd(2)),'Color','b','LineWidth',1, 'LineStyle',':')
plot(s_gaitPercent223(s_kinStart(3):s_kinEnd(3)),s_ankle_angle_l(s_kinStart(3):s_kinEnd(3)),'Color','b','LineWidth',1, 'LineStyle',':')
plot(s_xavg,s_ankavg, 'Color','b','LineWidth',2)

subplot(3,1,2)
plot(gaitPercent2(kinStart(1):kinEnd(1)),knee_angle_l(kinStart(1):kinEnd(1)), 'Color','r','LineWidth',1, 'LineStyle',':')
hold on
plot(gaitPercent222(kinStart(2):kinEnd(2)),knee_angle_l(kinStart(2):kinEnd(2)),'Color','r','LineWidth',1, 'LineStyle',':')
plot(gaitPercent223(kinStart(3):kinEnd(3)),knee_angle_l(kinStart(3):kinEnd(3)),'Color','r','LineWidth',1, 'LineStyle',':')
plot(xavg,kneeavg, 'Color','r','LineWidth',2)
ylabel(sprintf('Knee Angle (deg)\n(flexion > 0, extension < 0)'));
xlabel("Gait Cycle (%)")
grid on
plot(s_gaitPercent2(s_kinStart(1):s_kinEnd(1)),s_knee_angle_l(s_kinStart(1):s_kinEnd(1)), 'Color','b','LineWidth',1, 'LineStyle',':')
plot(s_gaitPercent222(s_kinStart(2):s_kinEnd(2)),s_knee_angle_l(s_kinStart(2):s_kinEnd(2)), 'Color','b','LineWidth',1, 'LineStyle',':')
plot(s_gaitPercent223(s_kinStart(3):s_kinEnd(3)),s_knee_angle_l(s_kinStart(3):s_kinEnd(3)), 'Color','b','LineWidth',1, 'LineStyle',':')
plot(s_xavg,s_kneeavg, 'Color','b','LineWidth',2)

subplot(3,1,3)
plot(gaitPercent2(kinStart(1):kinEnd(1)),hip_angle_l(kinStart(1):kinEnd(1)),'Color','r','LineWidth',1,'LineStyle',':')
hold on
plot(gaitPercent222(kinStart(2):kinEnd(2)),hip_angle_l(kinStart(2):kinEnd(2)),'Color','r','LineWidth',1, 'LineStyle',':')
plot(gaitPercent223(kinStart(3):kinEnd(3)),hip_angle_l(kinStart(3):kinEnd(3)),'Color','r','LineWidth',1, 'LineStyle',':')
plot(xavg,hipavg, 'Color','r','LineWidth',2)
plot(s_gaitPercent2(s_kinStart(1):s_kinEnd(1)),s_hip_angle_l(s_kinStart(1):s_kinEnd(1)),'Color','b','LineWidth',1, 'LineStyle',':')
plot(s_gaitPercent222(s_kinStart(2):s_kinEnd(2)),s_hip_angle_l(s_kinStart(2):s_kinEnd(2)),'Color','b','LineWidth',1, 'LineStyle',':')
plot(s_gaitPercent223(s_kinStart(3):s_kinEnd(3)),s_hip_angle_l(s_kinStart(3):s_kinEnd(3)),'Color','b','LineWidth',1, 'LineStyle',':')
plot(s_xavg,s_hipavg, 'Color','b','LineWidth',2)
ylabel("Hip Angle")
xlabel("Gait Cycle (%)")
grid on


%Additional plots for paper
%defining heel strike time
figure
subplot(2,1,1)
plot(GRFtime,GRFy1, 'Color','r')
hold on
yline(20, '--',Label='20 N Threshold')
xline(heelStrikeTime, '--',{'Heel Strike'})
plot(heelTime,GRFy1(next20),'ro')
xlabel("Time (s)")
ylabel("GRFy (N)")
title("Determination of Gait Cycles using Vertical Ground Reaction Forces")
grid on

subplot(2,1,2)
plot(s_GRFtime,s_GRFy1,'Color','b')
hold on
yline(20, '--',Label='20 N Threshold')
xline(s_heelStrikeTime, '--',{'Heel Strike'})
plot(s_heelTime,s_GRFy1(s_next20),'ro')
xlabel("Time (s)")
ylabel("GRFy (N)")
title("Determination of Gait Cycles using Vertical Ground Reaction Forces")
grid on

%kneeMoment1 = (data{1:end,ind});
% ind = (headers=="ankle_angle_l_moment");
% ankleMoment1 = (data{1:end,ind});
% ind = (headers=="hip_flexion_l_moment");
% hipMoment1 = (data{1:end,ind});


%checking other gait cycles
% figure
% plot(GRFtime(ind(2):ind2(2)),GRFy1(ind(2):ind2(2)))
% figure
% plot(GRFtime(ind(3):ind2(3)),GRFy1(ind(3):ind2(3)))

%plotting for sanity check: kinematic times should match with COP times
% figure
% subplot(3,1,1)
% plot(time,ankle_angle_l)
% hold on
% % plot(time,ankle_angle_l)
% xlabel("Time (s)")
% ylabel("Ankle Angle (degrees)")

%start and end times (in terms of GRF data, higher frequency sample) for
%each gait instance

% for i=1:4
%     xline(heelStrikeTime(i),'--',{'Heel Strike'});
%     xline(footFlatTime(i),'--',{'Foot Flat'});
%     xline(midstanceTime(i),'--',{'Midstance'});
%     xline(heelOffTime(i),'--',{'Heel-off'})
%     xline(toeOffTime(i),'--',{'Toe-off'})
%     i=i+1;
% end
% 
% subplot(3,1,2)
% plot(time,knee_angle_l)
% 
% subplot(3,1,3)
% plot(GRFtime,GRFy1)
% xlabel("Time (s)")
% ylabel("Vertical Ground Reaction Force (N)")
% hold on
% %plot(GRFtime,GRFy2)
% plot(GRFtime(locs),GRFy1(locs),'ro') %plots maxes
% plot(GRFtime(locs3),GRFy1(locs3),'ro')%plots start and end
% plot(GRFtime(locs5),GRFy1(locs5),'ro')
% 
% 
% for i=1:4
%     xline(heelStrikeTime(i),'--',{'Heel Strike'});
%     xline(footFlatTime(i),'--',{'Foot Flat'});
%     xline(midstanceTime(i),'--',{'Midstance'});
%     xline(heelOffTime(i),'--',{'Heel-off'})
%     xline(toeOffTime(i),'--',{'Toe-off'})
%     i=i+1;
% end

% function newTime= normalize(x)
% gaitMin = min(x);
% gaitMax = max(x);
% normTime = (x-gaitMin)./(gaitMax-gaitMin);
% newTime = normTime.*100;
% end