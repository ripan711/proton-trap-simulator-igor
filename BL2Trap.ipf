#pragma TextEncoding = "UTF-8"
#pragma rtGlobals=3
#pragma IgorVersion=9.00

// BL2 proton trap 1.3.2 | Igor Pro 9
// Based on Ripan Biswas's September 2023 trap procedure and dissertation, Chapters 5 and 6.
// Positions in mm, velocities in m/s, field in T, potential in V and proton energies in eV.

Menu "Proton Trap"
    "Open trap panel", TNAction("open")
    "Study settings and results", TNAction("study")
    "Run history", TNAction("history")
    "Full run details", TNAction("details")
    "Export run history...", TNAction("allTSV")
    "Nico 2005 dimensions", TNAction("nicoTable")
    "Applied electrodes", TNAction("stack")
    "Choose background regions...", TNAction("regions")
    "Background fit and regions", TNAction("bgInfo")
    "Save current result", TNAction("saveRun")
    "Demo inputs", TNAction("load")
    "Beam and integration settings", TNAction("options")
    "Edit individual dimensions", TNAction("dimensions")
    "Import beam TIFF...", TNAction("tiff")
    "Choose a field folder...", TNAction("folder")
    "Compare field and beam models", TNAction("compare")
    "Enter measured rate ratios", TNAction("entries")
    "Fit ratios with scan factors", TNAction("fitScan")
    "-"
    "Open independent figure", TNAction("figure")
    "Export front graph...", TNAction("savegraph")
    "3D potential", TNAction("surface")
    "3D field lines", TNAction("lines3D")
    "3D corrected beam", TNAction("beam3D")
    "3D birth positions", TNAction("cloud")
    "3D guiding center", TNAction("orbit")
    "-"
    "Run numerical checks", TNAction("checks")
End

Constant TNMass=1.67262192595e-27
Constant TNCharge=1.602176634e-19
StrConstant TNKeys="Family;Central;Door;Ends;Length;Spacer;Edge;Bore;DoorV;MirrorV;CountsOnly;IdealGoal;ThesisMode;Dimensions;Field;Tesla;Beam;Diverge;Angle;RadiusOne;Limit;Pixel;Background;Border;Level;Center;CenterX;CenterY;Weighting;Mesh;Periods;MaxSteps;Goal;StopRule;Seed;StartZ;EndZ;ScanFirst;ScanLast;Ceiling;PlaneZ;R2;Baseline;AngleMode;PlotRadius;ViewAngle;SeedMode;"
StrConstant TNHeaders="ID;BirthX;BirthY;BirthZ;SourceR;BirthR;Energy;Vx;Vy;Vz;GCx;GCy;GCz;LastX;LastY;LastZ;Status;Steps;TurnsUp;TurnsDown;MinParallel;MaxAbsXY;Failure;BirthB;Mu_eV_T;Total_eV;"
StrConstant TNScanKeys="Coordinate;Grounded;DoorNo;FirstGround;MirrorLow;MirrorHigh;DoorLow;DoorHigh;SeedRun;Vertices;Trapped;Upstream;Downstream;Unknown;PLow;PHigh;Fraction;SE;IdealSeed;IdealN;IdealT;IdealUnknown;IdealP;Factor;FactorSE;HistoricalSE;CaseID;Omitted;Theta_rad;LinearFit;Residual;ResidualSE;Complete;IdealComplete;"
StrConstant TNViews="Axial potential;Potential map;Field magnitude;Field line;Raw beam image;Beam background;Corrected beam;Radial profile;Recoil spectrum;Birth radius;Birth plane;Axial births;Trapped births;Escaped births;Guiding-center path;Energy balance;Trapping fraction;Correction factor;Scan residual;Beam probability;Field components;Recoil sample;Velocity vs z;Energy vs z;Birth outcomes;Birth positions in x and y;Electrode bias;Vertex counts;Case fractions;Case differences;Case factors;"

Function TNLabels(data,axisNo,names)
    Wave data
    Variable axisNo
    String names
    Variable ii
    for(ii=0;ii<ItemsInList(names);ii+=1)
        SetDimLabel axisNo,ii,$(StringFromList(ii,names)),data
    endfor
End

Function TNInit()
    NewDataFolder/O root:Packages
    NewDataFolder/O/S root:Packages:BL2Demo13
    Wave/Z priorPlan=Plan
    if(WaveExists(priorPlan))
        return 0
    endif
    Make/O/D/N=(ItemsInList(TNKeys)) Plan
    TNLabels(Plan,0,TNKeys)
    TNBlankTables()
    TNClearRegions()
    Variable/G historyRows=0,batchStart=0
    Make/O/D/N=4 Faces
    Make/O/D/N=10 FieldState
    Make/O/D/N=8 BeamStats=0
    Make/O/D/N=10 Totals=0
    Variable/G prepared=0,ran=0,scanned=0,viewID=0,caseNo=1,hasField=0,hasImage=0
    Variable/G picked=1,scanType=0,hasPath=0,modelRevision=0,stampRevision=-1,scaleUI=1
    String/G notice="Choose a model, then build the fields or run a sample."
    Variable/G autoWrite=0
    String/G lastFile=""
    String/G fieldOrigin="",imageOrigin="",beamID="",whichFigure=""
    TNDefaults(2)
End

Function TNDefaults(fam)
    Variable fam
    Wave Plan
    Variable priorPitch=Plan[%Pixel]
    Plan=0
    Plan[%Family]=fam
    Plan[%Ends]=5-fam
    Plan[%Central]=fam==2 ? 5 : 2
    Plan[%Door]=1
    Plan[%Length]=fam==2 ? 18.6 : 26.6
    Plan[%Spacer]=fam==2 ? 3 : 4.8
    Plan[%Edge]=fam==2 ? 22 : 25.4
    Plan[%Bore]=fam==2 ? 13 : 12.7
    Plan[%DoorV]=800
    Plan[%MirrorV]=800
    Plan[%Tesla]=4.57
    Plan[%Angle]=2.1
    Plan[%RadiusOne]=3.31
    Plan[%Limit]=3.31
    Plan[%Pixel]=0.2
    Plan[%Border]=16
    Plan[%CenterX]=50
    Plan[%CenterY]=50
    Plan[%Mesh]=0.5
    Plan[%Periods]=5
    Plan[%MaxSteps]=100000
    Plan[%Goal]=1000
    Plan[%Seed]=711
    Plan[%EndZ]=400
    Plan[%ScanFirst]=5-fam
    Plan[%ScanLast]=fam==2 ? 10 : 8
    Plan[%Ceiling]=1000000
    Plan[%PlaneZ]=400
    Plan[%R2]=6.93
    Plan[%Baseline]=1700
    Plan[%PlotRadius]=4
    Plan[%ViewAngle]=0
    NVAR caseNo,hasImage
    caseNo=1
    if(hasImage==2)
        Plan[%Center]=1
        Plan[%Pixel]=priorPitch
    endif
End

Function TNCase(nCase)
    Variable nCase
    Wave Plan
    NVAR caseNo
    TNApplyCase(Plan,nCase)
    if(Plan[%ThesisMode])
        Plan[%Goal]=nCase==1 ? 250000000 : 50000000
    endif
    caseNo=nCase
End

Function TNApplyCase(Plan,nCase)
    Wave Plan
    Variable nCase
    Variable second=Plan[%Family]==2
    if(nCase==6 && second)
        Abort "Case 6 is defined for Mark III only."
    endif
    Plan[%Ends]=second ? 3 : 2
    Plan[%Dimensions]=second ? (nCase>1) : (nCase==5 ? 2 : 0)
    Plan[%Field]=second ? nCase==5 : (nCase>=2 && nCase<=5)
    Plan[%Beam]=nCase>=3
    Plan[%Diverge]=nCase>=4
End

Function TNInt(v,low,high)
    Variable v,low,high
    return numtype(v)==0 && round(v)==v && v>=low && v<=high
End

Function TNTheta(cfg)
    Wave cfg
    if(!cfg[%Beam] || !cfg[%Diverge])
        return 0
    endif
    if(cfg[%AngleMode]==2)
        return atan2(cfg[%R2]-cfg[%RadiusOne],cfg[%Baseline])
    endif
    if(cfg[%AngleMode])
        return (cfg[%R2]-cfg[%RadiusOne])/cfg[%Baseline]
    endif
    return 0.001*cfg[%Angle]
End

Function TNCount(cfg)
    Wave cfg
    return cfg[%Family]==2 ? 16 : 12
End

Function TNValidate(cfg)
    Wave cfg
    NVAR hasImage,hasField
    Variable ii,last=TNCount(cfg)
    for(ii=0;ii<numpnts(cfg);ii+=1)
        if(numtype(cfg[ii]))
            Abort "A setting is missing or nonfinite."
        endif
    endfor
    if(!TNInt(cfg[%Family],2,3) || !TNInt(cfg[%Ends],1,7) || !TNInt(cfg[%Door],1,last) || !TNInt(cfg[%Central],1,last-2*cfg[%Ends]-cfg[%Door]+1))
        Abort "The door, grounded section and mirror must fit inside the selected stack."
    endif
    if(!TNInt(cfg[%Dimensions],0,2) || !TNInt(cfg[%Beam],0,1) || !TNInt(cfg[%Field],0,1) || !TNInt(cfg[%Diverge],0,1))
        Abort "Check the stack, beam and field selections."
    endif
    if(!TNInt(cfg[%Center],0,2) || !TNInt(cfg[%Background],0,4) || !TNInt(cfg[%Weighting],0,1) || !TNInt(cfg[%AngleMode],0,2) || !TNInt(cfg[%StopRule],0,1))
        Abort "Check the image, angle and stopping modes."
    endif
    if(cfg[%Length]<=0 || cfg[%Spacer]<0)
        Abort "Use a positive nominal electrode length and a nonnegative gap."
    endif
    if(cfg[%Bore]<5 || cfg[%Bore]>20 || cfg[%Edge]<0 || cfg[%DoorV]<0 || cfg[%DoorV]>5000 || cfg[%MirrorV]<0 || cfg[%MirrorV]>5000 || cfg[%Tesla]<=0)
        Abort "Check the bore radius (5 to 20 mm), offset, voltage and positive axial field."
    endif
    if(!TNInt(cfg[%ThesisMode],0,1) || !TNInt(cfg[%CountsOnly],0,1) || !TNInt(cfg[%IdealGoal],0,10000000000))
        Abort "Check the recording mode and ideal target."
    endif
    if(cfg[%StopRule] && cfg[%IdealGoal]>cfg[%Ceiling])
        Abort "Raise the vertex ceiling above the ideal target."
    endif
    if(cfg[%Mesh]<0.125 || cfg[%Mesh]>1 || abs(400/cfg[%Mesh]-round(400/cfg[%Mesh]))>1e-7)
        Abort "Choose a mesh that divides 400 mm exactly, for example 0.5 or 0.25 mm."
    endif
    if(cfg[%StartZ]<0 || cfg[%EndZ]>400 || cfg[%EndZ]<=cfg[%StartZ] || cfg[%PlotRadius]<0 || cfg[%PlotRadius]>floor((cfg[%Bore]-1)/cfg[%Mesh])*cfg[%Mesh])
        Abort "Check the birth interval and plotted radius against the potential grid."
    endif
    if(!TNInt(cfg[%SeedMode],0,1) || !TNInt(cfg[%Seed],1,1000000000) || !TNInt(cfg[%Goal],1,10000000000) || !TNInt(cfg[%MaxSteps],1,1000000) || cfg[%Periods]<=0 || cfg[%Periods]>100)
        Abort "Check the integer seed, event count, step limit and periods per step."
    endif
    if(cfg[%StopRule] && !TNInt(cfg[%Ceiling],cfg[%Goal],10000000000))
        Abort "The vertex ceiling must be an integer at least as large as the requested count."
    endif
    if(cfg[%RadiusOne]<=0 || (cfg[%AngleMode]!=0 && cfg[%Baseline]<=0) || cfg[%Pixel]<=0 || cfg[%Limit]<0 || cfg[%Border]<=0 || cfg[%Border]>=50)
        Abort "Check the pixel scale, radii, image separation and background border."
    endif
    if(TNTheta(cfg)<0 || TNTheta(cfg)>=pi/2 || 1+(cfg[%PlaneZ]-cfg[%EndZ])*tan(TNTheta(cfg))/cfg[%RadiusOne]<=0)
        Abort "The divergence angle or source plane gives an invalid beam radius."
    endif
    if(cfg[%Beam] && !hasImage)
        Abort "Load the demo inputs or a grayscale beam image first."
    endif
    if(cfg[%Field] && !hasField)
        Abort "Load the demo inputs or choose the folder with the nine field tables."
    endif
End

// Numbering runs upstream to downstream. Build from the downstream face of electrode N.
Function TNStack(cfg)
    Wave cfg
    Wave Faces
    Variable ne=TNCount(cfg),ii,edgeZ=cfg[%Edge],id=cfg[%Door]-1,dm=cfg[%Ends],im=id+dm+cfg[%Central]
    Make/O/D/N=(ne) Electrode,LengthMM,GapMM,LowZ,HighZ,BiasV
    Electrode=p+1
    LengthMM=cfg[%Length]
    GapMM=cfg[%Spacer]
    if(cfg[%Dimensions]==1)
        if(ne!=16)
            Abort "The published element table applies to Mark II only."
        endif
        TNNico(LengthMM,GapMM)
    elseif(cfg[%Dimensions]==2)
        Wave dims=$TNDimName(cfg)
        if(DimSize(dims,0)!=ne || DimSize(dims,1)!=3)
            Abort "Keep one row per electrode and all three columns."
        endif
        for(ii=0;ii<ne;ii+=1)
            if(dims[ii][0]!=ii+1 || numtype(dims[ii][1]) || dims[ii][1]<=0)
                Abort "Check the upstream numbering and length of electrode "+num2istr(ii+1)+"."
            endif
            if(ii<ne-1 && (numtype(dims[ii][2]) || dims[ii][2]<=0))
                Abort "Enter the measured gap after electrode "+num2istr(ii+1)+"."
            endif
        endfor
        if(dims[ne-1][2]!=0 || numtype(dims[ne-1][2]))
            Abort "The final electrode has no following spacer. Set its gap to zero."
        endif
        LengthMM=dims[p][1]
        GapMM=dims[p][2]
    endif
    GapMM[ne-1]=0
    for(ii=ne-1;ii>=0;ii-=1)
        if(numtype(LengthMM[ii]+GapMM[ii]) || LengthMM[ii]<=0 || GapMM[ii]<0)
            Abort "Check the electrode lengths and gaps."
        endif
        LowZ[ii]=edgeZ
        HighZ[ii]=edgeZ+LengthMM[ii]
        if(ii>0)
            edgeZ=HighZ[ii]+GapMM[ii-1]
        endif
    endfor
    if(HighZ[0]>400)
        Abort "The stack extends beyond 400 mm."
    endif
    BiasV=0
    BiasV[id,id+dm-1]=cfg[%DoorV]
    BiasV[im,im+dm-1]=cfg[%MirrorV]
    Faces[0]=LowZ[im+dm-1]
    Faces[1]=HighZ[im]
    Faces[2]=LowZ[id+dm-1]
    Faces[3]=HighZ[id]
End

// Outside a biased band, sum the decaying part of the Bertram solution.
// Keeping these small terms avoids subtracting two numbers close to one.
Function TNBandTail(freqZ,distZ,spanZ,bias)
    Variable freqZ,distZ,spanZ,bias
    if(bias==0)
        return 0
    endif
    return bias*exp(-freqZ*distZ)*(1-exp(-freqZ*spanZ))
End

Function TNResolveTails(gridV,facesZ,dr,rr,vm,vd)
    Wave gridV,facesZ
    Variable dr,rr,vm,vd
    Make/FREE/D/N=16 zerosJ={2.4048255576957724,5.5200781102863106,8.6537279129110125,11.791534439014281,14.930917708487787,18.071063967910924,21.211636629879258,24.352471530749302,27.493479132040253,30.634606468431976,33.775820213573567,36.917098353664045,40.05842576462824,43.19979171317673,46.341188371661815,49.482609897397815}
    Variable nz=DimSize(gridV,0),nr=DimSize(gridV,1),ii,jj,zz,dm,dd,rate
    Make/FREE/D/N=(16,nr) JWeight
    Make/FREE/D/N=(nz,16) DecayTerms=0
    Make/FREE/D/N=(nz) useTail=0
    for(jj=0;jj<16;jj+=1)
        JWeight[jj][]=BesselJ(0,zerosJ[jj]*q*dr/rr)/(zerosJ[jj]*BesselJ(1,zerosJ[jj]))
    endfor
    for(ii=0;ii<nz;ii+=1)
        zz=ii*dr
        dm=max(facesZ[0]-zz,zz-facesZ[1])
        dd=max(facesZ[2]-zz,zz-facesZ[3])
        if((vm==0 || dm>=rr) && (vd==0 || dd>=rr))
            useTail[ii]=1
            for(jj=0;jj<16;jj+=1)
                rate=zerosJ[jj]/rr
                DecayTerms[ii][jj]=TNBandTail(rate,dm,facesZ[1]-facesZ[0],vm)+TNBandTail(rate,dd,facesZ[3]-facesZ[2],vd)
            endfor
        endif
    endfor
    MatrixOp/FREE TailV=DecayTerms x JWeight
    gridV=useTail[p] ? TailV[p][q] : gridV[p][q]
    WaveStats/Q gridV
    if(V_npnts!=nz*nr || V_min<0 || V_max>max(vm,vd)+1e-7)
        Abort "The potential grid failed the boundary check. No transport was run."
    endif
End

Function TNPotential(cfg)
    Wave cfg
    Wave Faces
    Variable dr=cfg[%Mesh],nr=1+floor((cfg[%Bore]-1)/dr),nz=1+round(400/dr)
    Variable dk=0.005,nk=6401,jj,kk,rr=cfg[%Bore]
    Make/FREE/D/N=(nk) Freq
    Make/FREE/D/N=(nz) Axial
    Make/FREE/D/N=(nk,nr) RatioI
    Make/FREE/D/N=(nz,nk) Kernel
    Freq=dk*p
    Axial=dr*p
    for(jj=0;jj<nr;jj+=1)
        RatioI[][jj]=Besseli(0,Freq[p]*jj*dr)/Besseli(0,Freq[p]*rr)
    endfor
    // Faces are ordered in increasing z. The mirror is downstream.
    Variable vm=cfg[%MirrorV],vd=cfg[%DoorV]
    Kernel[][0]=0.5*(vm*(Faces[1]-Faces[0])+vd*(Faces[3]-Faces[2]))
    for(jj=1;jj<nk;jj+=1)
        kk=Freq[jj]
        Kernel[][jj]=(2/kk)*(vm*cos(kk*(Axial[p]-0.5*(Faces[1]+Faces[0])))*sin(0.5*kk*(Faces[1]-Faces[0]))+vd*cos(kk*(Axial[p]-0.5*(Faces[3]+Faces[2])))*sin(0.5*kk*(Faces[3]-Faces[2])))
    endfor
    Kernel[][nk-1]*=0.5
    MatrixOp/O PhiZR=Kernel x RatioI
    PhiZR*=dk/pi
    TNResolveTails(PhiZR,Faces,dr,rr,vm,vd)
    SetScale/P x 0,dr,"",PhiZR
    SetScale/P y 0,dr,"",PhiZR
    Make/O/D/N=(nz) AxisV,OuterV,FieldMag,FieldX,FieldY,FieldZ
    SetScale/P x 0,dr,"",AxisV,OuterV,FieldMag,FieldX,FieldY,FieldZ
    AxisV=PhiZR[p][0]
    OuterV=Interp2D(PhiZR,Axial[p],cfg[%PlotRadius])
End

Function TNBlankTables()
    Make/O/D/N=(16,3) MarkII_mm=NaN
    Make/O/D/N=(12,3) MarkIII_mm=NaN
    MarkII_mm[][0]=p+1
    MarkIII_mm[][0]=p+1
    MarkII_mm[15][2]=0
    MarkIII_mm[11][2]=0
    TNLabels(MarkII_mm,1,"Electrode;Length_mm;NextGap_mm;")
    TNLabels(MarkIII_mm,1,"Electrode;Length_mm;NextGap_mm;")
End

Function/S TNDimName(cfg)
    Wave cfg
    return SelectString(cfg[%Family]==3,"MarkII_mm","MarkIII_mm")
End

Function TNNico(eVals,gVals)
    Wave eVals,gVals
    eVals={18.600,18.479,18.646,18.591,18.759,18.573,18.481,18.550,18.600,18.599,18.576,18.562,18.593,18.558,18.586,18.600}
    gVals={3,3.005,2.951,3.014,2.997,3.002,3.008,3.003,3.019,3.002,3.001,2.998,3.005,2.929,3.002,0}
End

Function TNNicoTable(writeIt)
    Variable writeIt
    Make/FREE/D/N=16 eData,gData
    TNNico(eData,gData)
    Make/O/D/N=(16,5) NicoValues
    TNLabels(NicoValues,1,"Electrode;Length_mm;NextGap_mm;DeltaLength_um;DeltaGap_um;")
    NicoValues[][0]=p+1
    NicoValues[][1]=eData[p]
    NicoValues[][2]=gData[p]
    NicoValues[][3]=1000*(eData[p]-18.6)
    NicoValues[][4]=1000*(gData[p]-3)
    NicoValues[15][2]=NaN
    NicoValues[15][4]=NaN
    if(writeIt)
        Save/J/I/U={0,0,1,0}/M="\n" NicoValues
    else
        KillWindow/Z TNNicoWindow
        Edit/K=1/N=TNNicoWindow/W=(60,75,855,515) NicoValues.ld as "Mark II  |  Nico et al. (2005), Table I  |  Differences from 18.600 and 3.000 mm"
        ModifyTable width=132,sigDigits=8
    endif
End

// Pixel bounds are inclusive and refer to the cropped detector image.
Function TNClearRegions()
    Make/O/D/N=(8,4) Regions=NaN
    TNLabels(Regions,1,"FirstX;LastX;FirstY;LastY;")
End

Function TNShowBoxes()
    Wave DraftBoxes
    NVAR nBoxes
    Make/O/D/N=48 BoxX=NaN,BoxY=NaN
    Variable ii,jj
    for(ii=0;ii<nBoxes;ii+=1)
        jj=6*ii
        BoxX[jj]=DraftBoxes[ii][0]-0.5
        BoxX[jj+1,jj+2]=DraftBoxes[ii][1]+0.5
        BoxX[jj+3,jj+4]=BoxX[jj]
        BoxY[jj,jj+1]=DraftBoxes[ii][2]-0.5
        BoxY[jj+2,jj+3]=DraftBoxes[ii][3]+0.5
        BoxY[jj+4]=BoxY[jj]
    endfor
    if(WinType("TNRegionView"))
        TitleBox boxNote,win=TNRegionView,title=("Regions: "+num2istr(nBoxes)+" of 8. Drag A and B to opposite corners, then select Add box.")
    endif
End

Function TNRegionWindow()
    NVAR hasImage
    if(!hasImage)
        Abort "Load the reference image or a TIFF first."
    endif
    Wave InputImage,Regions
    KillWindow/Z TNRegionView
    Duplicate/O Regions,DraftBoxes
    Variable/G nBoxes=0
    Variable ii
    for(ii=0;ii<8;ii+=1)
        nBoxes+=numtype(Regions[ii][0])==0
    endfor
    TNShowBoxes()
    Wave BoxX,BoxY
    Display/K=1/N=TNRegionView/W=(45,48,716,688) as "Background regions  |  Raw beam image"
    ControlBar 88
    TNButton("boxAdd","Add box",8,6,74)
    TNButton("boxExact","Pixels...",86,6,72)
    TNButton("boxBack","Undo",162,6,58)
    TNButton("boxClear","Clear",224,6,55)
    TNButton("boxPlane","Apply plane",283,6,96)
    TNButton("boxMean","Apply mean",383,6,96)
    TitleBox boxNote,pos={14,40},frame=0,title="",fSize=12
    TitleBox draftNote,pos={14,62},frame=0,title="Orange shows the selection. Overlaps count once. Close to discard changes.",fSize=11
    AppendImage InputImage
    ModifyImage InputImage ctab={*,*,BlueHot,0},interpolate=0
    AppendToGraph BoxY vs BoxX
    ModifyGraph rgb(BoxY)=(65535,24000,2000),lsize(BoxY)=2,mirror=1,tick=2
    Variable spanPix=0.5*max(DimSize(InputImage,0),DimSize(InputImage,1))
    Variable pxMid=0.5*(DimSize(InputImage,0)-1),pyMid=0.5*(DimSize(InputImage,1)-1)
    SetAxis bottom (pxMid-spanPix),(pxMid+spanPix)
    SetAxis left (pyMid-spanPix),(pyMid+spanPix)
    ModifyGraph width={Plan,1,bottom,left}
    Label bottom "Image column x (pixel index)"
    Label left "Image row y (pixel index)"
    Cursor/I/N=1 A InputImage 1,1
    Cursor/I/N=1 B InputImage 8,8
    TNShowBoxes()
End

Function TNBoxEdit(cmd)
    String cmd
    Wave DraftBoxes,InputImage,Regions,Plan
    NVAR nBoxes,modelRevision
    Variable xa,xb,ya,yb,nx=DimSize(InputImage,0),ny=DimSize(InputImage,1)
    if(cmpstr(cmd,"boxClear")==0)
        nBoxes=0
        DraftBoxes=NaN
    elseif(cmpstr(cmd,"boxBack")==0)
        if(nBoxes>0)
            nBoxes-=1
            DraftBoxes[nBoxes][]=NaN
        endif
    elseif(cmpstr(cmd,"boxPlane")==0 || cmpstr(cmd,"boxMean")==0)
        if(!nBoxes)
            Abort "Add at least one background region."
        endif
        Variable nextMode=cmpstr(cmd,"boxPlane")==0 ? 3 : 4
        Make/FREE/D/N=(nx,ny) trialMask
        Make/FREE/D/N=4 trialStats
        TNBackground(InputImage,DraftBoxes,trialMask,trialStats,nextMode,Plan[%Border],0)
        TNResetResults()
        Regions=DraftBoxes[p][q]
        modelRevision+=1
        Plan[%Background]=nextMode
        Plan[%Beam]=1
        if(!Plan[%Center])
            Plan[%Center]=1
        endif
        NVAR caseNo
        caseNo=0
        TNBuild()
        KillWindow/Z TNRegionView
        TNPlot(6,0)
        TNProgress("Background updated using "+num2istr(trialStats[3])+" pixels. Check the corrected image before sampling.")
        return 0
    else
        if(nBoxes>=8)
            Abort "Eight regions are already selected. Use Undo to replace the last one."
        endif
        xa=pcsr(A,"TNRegionView")
        xb=pcsr(B,"TNRegionView")
        ya=qcsr(A,"TNRegionView")
        yb=qcsr(B,"TNRegionView")
        if(cmpstr(cmd,"boxExact")==0)
            Prompt xa,"First x pixel"
            Prompt xb,"Last x pixel"
            Prompt ya,"First y pixel"
            Prompt yb,"Last y pixel"
            DoPrompt "Add an inclusive rectangle",xa,xb,ya,yb
            if(V_flag)
                return 0
            endif
        endif
        if(!TNInt(xa,0,nx-1) || !TNInt(xb,0,nx-1) || !TNInt(ya,0,ny-1) || !TNInt(yb,0,ny-1))
            Abort "Use integer pixel indices inside the image."
        endif
        DraftBoxes[nBoxes][0]=min(xa,xb)
        DraftBoxes[nBoxes][1]=max(xa,xb)
        DraftBoxes[nBoxes][2]=min(ya,yb)
        DraftBoxes[nBoxes][3]=max(ya,yb)
        nBoxes+=1
    endif
    TNShowBoxes()
End

// Centering both coordinates removes the intercept from the two slope equations.
// Arbitrary rectangles generally have nonzero xy covariance.
Function TNBackground(img,boxes,maskW,coeff,modeNo,borderPct,levelVal)
    Wave img,boxes,maskW,coeff
    Variable modeNo,borderPct,levelVal
    Variable nx=DimSize(img,0),ny=DimSize(img,1),ii,jj,kk,x0,x1,y0,lastYY
    Variable ax=max(1,round(nx*borderPct/100)),ay=max(1,round(ny*borderPct/100))
    Variable mx=0,my=0,mz=0,nn=0,dx,dy,dv,xx=0,xy=0,yy=0,xv=0,yv=0,detVal
    maskW=0
    coeff=0
    if(modeNo==0)
        if(2*ax>=nx || 2*ay>=ny)
            Abort "The background strips cover the whole image."
        endif
        maskW=(p<ax || p>=nx-ax || q<ay || q>=ny-ay)
    elseif(modeNo>=3)
        for(kk=0;kk<DimSize(boxes,0);kk+=1)
            x0=boxes[kk][0]
            if(numtype(x0)==2)
                continue
            endif
            x1=boxes[kk][1]
            y0=boxes[kk][2]
            lastYY=boxes[kk][3]
            if(!TNInt(x0,0,nx-1) || !TNInt(x1,x0,nx-1) || !TNInt(y0,0,ny-1) || !TNInt(lastYY,y0,ny-1))
                Abort "Reselect the background regions for this crop."
            endif
            maskW[x0,x1][y0,lastYY]=1
        endfor
    endif
    for(jj=0;jj<ny;jj+=1)
        for(ii=0;ii<nx;ii+=1)
            if(numtype(img[ii][jj]))
                Abort "The image contains nonfinite pixels."
            endif
            if(maskW[ii][jj])
                nn+=1
                mx+=ii
                my+=jj
                mz+=img[ii][jj]
            endif
        endfor
    endfor
    if(modeNo==1 || modeNo==2)
        coeff[0]=modeNo==1 ? levelVal : 0
        return 0
    endif
    if(nn<1 || nn==nx*ny)
        Abort "Select background pixels outside the beam. Leave some image pixels unselected."
    endif
    mx/=nn
    my/=nn
    mz/=nn
    coeff[0]=mz
    coeff[3]=nn
    if(modeNo==4)
        return 0
    endif
    for(jj=0;jj<ny;jj+=1)
        for(ii=0;ii<nx;ii+=1)
            if(maskW[ii][jj])
                dx=ii-mx
                dy=jj-my
                dv=img[ii][jj]-mz
                xx+=dx*dx
                xy+=dx*dy
                yy+=dy*dy
                xv+=dx*dv
                yv+=dy*dv
            endif
        endfor
    endfor
    detVal=xx*yy-xy*xy
    if(nn<3 || detVal<=1e-12*xx*yy)
        Abort "A plane needs noncollinear pixels. Add a wider region or use Apply mean."
    endif
    coeff[1]=(xv*yy-yv*xy)/detVal
    coeff[2]=(yv*xx-xv*xy)/detVal
    coeff[0]=mz-coeff[1]*mx-coeff[2]*my
End


// Keep the individual z values from the magnetic calculation. Their printed spacing varies.
Function TNFieldPlane(baseDir,iy)
    String baseDir
    Variable iy
    Wave MapX,MapY,MapZ,ZNodes
    String fileStr=baseDir+"BL2Bfield0"+num2istr(iy)+".txt"
    LoadWave/G/D/Q/O/A=tnColumn fileStr
    if(V_flag!=7)
        Abort "Expected seven numeric columns in a calculated field file."
    endif
    Wave xx=$StringFromList(0,S_waveNames),yy=$StringFromList(1,S_waveNames),zz=$StringFromList(2,S_waveNames)
    Wave fx=$StringFromList(3,S_waveNames),fy=$StringFromList(4,S_waveNames),fz=$StringFromList(5,S_waveNames),mag=$StringFromList(6,S_waveNames)
    Variable ii,ix,iz,bval
    if(numpnts(xx)!=6800 || numpnts(yy)!=6800 || numpnts(zz)!=6800 || numpnts(fx)!=6800 || numpnts(fy)!=6800 || numpnts(fz)!=6800 || numpnts(mag)!=6800)
        Abort "A field table has missing or extra nodes."
    endif
    for(ii=0;ii<6800;ii+=1)
        ix=floor(ii/400)
        iz=mod(ii,400)
        if(iy==0 && ix==0)
            ZNodes[iz]=1000*zz[ii]
            if(iz>0)
                if(ZNodes[iz]<=ZNodes[iz-1])
                    Abort "The field z axis must increase."
                endif
            endif
        endif
        if(numtype(xx[ii]+yy[ii]+zz[ii]+fx[ii]+fy[ii]+fz[ii]+mag[ii]))
            Abort "A magnetic field value is missing."
        endif
        if(abs(xx[ii]*1000-ix+8)>1e-7 || abs(yy[ii]*1000-iy)>1e-7 || abs(zz[ii]*1000-ZNodes[iz])>1e-7)
            Abort "Check the units and order of the magnetic field nodes."
        endif
        bval=sqrt(fx[ii]^2+fy[ii]^2+fz[ii]^2)
        if(fz[ii]<=0 || abs(bval-mag[ii])>1e-5)
            Abort "The field magnitude or the sign of Bz is inconsistent."
        endif
        MapX[ix][iy][iz]=fx[ii]
        MapY[ix][iy][iz]=fy[ii]
        MapZ[ix][iy][iz]=fz[ii]
    endfor
End

Function TNFieldLoad(baseDir)
    String baseDir
    NVAR hasField,modelRevision
    SVAR fieldOrigin
    hasField=0
    modelRevision+=1
    Make/O/D/N=(17,9,400) MapX,MapY,MapZ
    Make/O/D/N=400 ZNodes
    Variable ii
    for(ii=0;ii<9;ii+=1)
        TNFieldPlane(baseDir,ii)
    endfor
    if(abs(ZNodes[0])>1e-9 || abs(ZNodes[399]-400)>1e-9)
        Abort "The field tables must cover z from 0 to 400 mm."
    endif
    hasField=1
    fieldOrigin=baseDir
End

Function TNReference(baseDir)
    String baseDir
    Wave Plan
    NVAR hasImage,modelRevision
    SVAR imageOrigin,beamID
    String fileStr=baseDir+"Demo.txt"
    hasImage=0
    modelRevision+=1
    LoadWave/G/D/Q/O/A=tnSignal fileStr
    if(V_flag!=1)
        Abort "Expected one column of synthetic beam image intensities."
    endif
    Wave intensityIn=$StringFromList(0,S_waveNames)
    if(numpnts(intensityIn)!=10201)
        Abort "The synthetic beam crop must contain 101 by 101 pixels."
    endif
    Make/O/D/N=(101,101) InputImage=intensityIn[p+101*q]
    imageOrigin="Demo.txt (synthetic)"
    beamID="DEMO-01"
    SetScale/P x 0,1,"",InputImage
    SetScale/P y 0,1,"",InputImage
    TNClearRegions()
    hasImage=1
    Plan[%Pixel]=0.2
    Plan[%Background]=0
    Plan[%Border]=16
    Plan[%Center]=0
    Plan[%CenterX]=50
    Plan[%CenterY]=50
End

Function TNImportImage()
    Wave Plan
    NVAR hasImage,modelRevision
    SVAR imageOrigin,beamID
    ImageLoad/O/N=TNPhoto/T=tiff ""
    if(!V_flag)
        return -1
    endif
    Wave rawIn=$StringFromList(0,S_waveNames)
    if(WaveDims(rawIn)!=2 || V_numImages!=1)
        Abort "Select a single two-dimensional grayscale TIFF exposure."
    endif
    Variable x0=0,y0=0,nx=DimSize(rawIn,0),ny=DimSize(rawIn,1),pix=Plan[%Pixel]
    String fileID=S_fileName,userID=S_fileName
    Prompt userID,"Beam image ID"
    Prompt x0,"First x pixel (zero based)"
    Prompt y0,"First y pixel (zero based)"
    Prompt nx,"Width in pixels"
    Prompt ny,"Height in pixels"
    Prompt pix,"Pixel pitch (mm)"
    DoPrompt "Crop one beam exposure",x0,y0,nx,ny,pix,userID
    if(V_flag)
        return -1
    endif
    if(!TNInt(x0,0,DimSize(rawIn,0)-1) || !TNInt(y0,0,DimSize(rawIn,1)-1) || !TNInt(nx,12,DimSize(rawIn,0)-x0) || !TNInt(ny,12,DimSize(rawIn,1)-y0) || numtype(pix) || pix<=0)
        Abort "The crop or pixel pitch is invalid."
    endif
    if(!strlen(userID) || StringMatch(userID,"*\t*") || StringMatch(userID,"*\r*") || StringMatch(userID,"*\n*"))
        Abort "Enter a single-line image ID."
    endif
    beamID=userID
    Make/O/D/N=(nx,ny) InputImage=rawIn[x0+p][y0+q]
    sprintf imageOrigin,"TIFF %s  x=%d y=%d w=%d h=%d",fileID,x0,y0,nx,ny
    Plan[%Pixel]=pix
    Plan[%Center]=1
    Plan[%Beam]=1
    SetScale/P x 0,1,"",InputImage
    SetScale/P y 0,1,"",InputImage
    TNClearRegions()
    Plan[%Background]=0
    hasImage=2
    modelRevision+=1
    return 0
End

// Fit in pixel coordinates before applying the calibrated distance scale.
Function TNBeam(cfg)
    Wave cfg
    Wave InputImage,BeamStats
    NVAR hasImage
    Wave Regions
    Variable nx=DimSize(InputImage,0),ny=DimSize(InputImage,1),ii,jj,vv,pix=cfg[%Pixel]
    Variable cx=cfg[%CenterX],cy=cfg[%CenterY],rr,ip,frac,nr,lim=cfg[%Limit],nUse,totalArea=0,subArea=0
    Make/O/D/N=(nx,ny) RawImage,PlaneImage,CleanImage,BgMask
    Make/O/D/N=4 BgFit
    TNLabels(BgFit,0,"AtPixel00;SlopeX;SlopeY;SelectedPixels;")
    TNBackground(InputImage,Regions,BgMask,BgFit,cfg[%Background],cfg[%Border],cfg[%Level])
    RawImage=InputImage[p][q]
    PlaneImage=BgFit[0]+p*BgFit[1]+q*BgFit[2]
    CleanImage=RawImage-PlaneImage
    SetScale/P x 0,1,"",CleanImage
    SetScale/P y 0,1,"",CleanImage
    Variable V_FitError=0
    if(cfg[%Center]==1)
        CurveFit/Q/N Gauss2D CleanImage
        Wave/Z W_coef
        if(V_FitError || !WaveExists(W_coef))
            Abort "The Gaussian fit failed. Check the crop or specify the centroid manually."
        endif
        cx=W_coef[2]
        cy=W_coef[4]
    elseif(cfg[%Center]==0)
        if(hasImage!=1 || cfg[%Background]!=0 || cfg[%Border]!=16)
            Abort "The reference center requires the original synthetic beam fit. Choose Fit or Manual."
        endif
        cx=50
        cy=50
    endif
    if(numtype(cx+cy) || cx<0 || cy<0 || cx>nx-1 || cy>ny-1)
        Abort "The fitted or supplied center is outside the image."
    endif
    SetScale/P x (-cx*pix),pix,"",RawImage,PlaneImage,CleanImage
    SetScale/P y (-cy*pix),pix,"",RawImage,PlaneImage,CleanImage
    nr=2+floor(sqrt(max(cx,nx-1-cx)^2+max(cy,ny-1-cy)^2))
    Make/O/D/N=(nr) RingMean=0,RingR,RingWeight=0,FullPDF
    for(jj=0;jj<ny;jj+=1)
        for(ii=0;ii<nx;ii+=1)
            rr=sqrt((ii-cx)^2+(jj-cy)^2)
            ip=floor(rr)
            frac=rr-ip
            vv=CleanImage[ii][jj]
            RingMean[ip]+=vv*(1-frac)
            RingMean[ip+1]+=vv*frac
            RingWeight[ip]+=1-frac
            RingWeight[ip+1]+=frac
        endfor
    endfor
    RingMean=RingWeight[p]>0 ? RingMean[p]/RingWeight[p] : 0
    RingR=p*pix
    FullPDF=max(0,RingMean[p])
    if(cfg[%Weighting])
        FullPDF*=pi*((RingR[p]+0.5*pix)^2-max(0,RingR[p]-0.5*pix)^2)
    endif
    for(ii=1;ii<nr;ii+=1)
        totalArea+=0.5*pix*(FullPDF[ii]+FullPDF[ii-1])
    endfor
    if(lim<=0 || lim>=RingR[nr-1])
        lim=RingR[nr-1]
    endif
    nUse=1+ceil(lim/pix-1e-10)
    if(nUse<2 || totalArea<=0 || numtype(totalArea))
        Abort "No positive radial probability. Check the image and subtraction."
    endif
    Make/O/D/N=(nUse) BeamR,BeamPDF,BeamCDF
    BeamR=min(p*pix,lim)
    BeamR[nUse-1]=lim
    BeamPDF=interp(BeamR[p],RingR,FullPDF)
    BeamCDF[0]=0
    for(ii=1;ii<nUse;ii+=1)
        subArea+=0.5*(BeamR[ii]-BeamR[ii-1])*(BeamPDF[ii]+BeamPDF[ii-1])
        BeamCDF[ii]=subArea
    endfor
    if(subArea<=0 || numtype(subArea))
        Abort "No beam remains inside the selected radius."
    endif
    BeamStats[0]=cx
    BeamStats[1]=cy
    BeamStats[2]=max(0,1-subArea/totalArea)
    BeamStats[3]=lim
    BeamStats[4]=BgFit[0]
    BeamStats[5]=BgFit[1]
    BeamStats[6]=BgFit[2]
    BeamCDF/=subArea
    BeamPDF/=subArea
    FullPDF/=totalArea
    BeamStats[7]=WaveMax(BeamPDF)
End

// The constant prefactor in Eq. 5.18 cancels in the normalized spectrum.
Function TNNachtmann(energyEV)
    Variable energyEV
    Variable mn=939.5654205,deltaM=mn-938.27208816,xx=(0.51099895/deltaM)^2
    Variable ss=1-2*mn*energyEV*1e-6/(deltaM^2),a1=1-xx/ss,term=a1*(1-ss)*2/3
    if(energyEV<=0 || energyEV>=751)
        return 0
    endif
    return a1^2*sqrt(1-ss)*(2*(1+xx/ss-ss)-term+1.2754^2*(2*(1+xx/ss+ss)-term))
End

Function TNRecoil()
    Make/O/D/N=751001 RecoilPDF=TNNachtmann(0.001*p)
    Variable integralEV=sum(RecoilPDF)*0.001
    RecoilPDF/=integralEV
    SetScale/P x 0,0.001,"",RecoilPDF
    Make/O/D/N=752 RecoilView=RecoilPDF[p*1000]
    SetScale/P x 0,1,"",RecoilView
End

// vec holds Bx, By, Bz, |B|. The last slots track RK proposals and peak excursion.
Function TNField(cfg,vec,xx,yy,zz,stage)
    Wave cfg,vec
    Variable xx,yy,zz,stage
    Variable iz
    vec[7]=max(vec[7],max(abs(xx),abs(yy)))
    vec[8]=stage
    if(numtype(xx+yy+zz))
        return -1
    endif
    if(!cfg[%Field])
        vec[0]=0
        vec[1]=0
        vec[2]=cfg[%Tesla]
        vec[3]=cfg[%Tesla]
        return 0
    endif
    if(abs(xx)>8 || abs(yy)>8 || zz<0 || zz>400)
        return -1
    endif
    Wave MapX,MapY,MapZ,ZNodes
    iz=BinarySearchInterp(ZNodes,zz)
    if(numtype(iz))
        return -1
    endif
    vec[0]=Interp3D(MapX,xx+8,abs(yy),iz)
    vec[1]=Interp3D(MapY,xx+8,abs(yy),iz)*(yy<0 ? -1 : 1)
    vec[2]=Interp3D(MapZ,xx+8,abs(yy),iz)
    vec[3]=sqrt(vec[0]^2+vec[1]^2+vec[2]^2)
    return (numtype(vec[3]) || vec[2]<=0) ? -1 : 0
End

// RK4 at constant vz for one time step. The endpoint is checked independently of k4.
Function TNAdvance(cfg,vec,xx,yy,zz,zt)
    Wave cfg,vec
    Variable xx,yy,zz,zt
    Variable dz=zt-zz,midZ=(zz+zt)/2,ax,ay,bx,by,cx,cy,dx,dy
    if(!cfg[%Field])
        vec[4]=xx
        vec[5]=yy
        vec[6]=zt
        return TNField(cfg,vec,xx,yy,zt,6)
    endif
    if(TNField(cfg,vec,xx,yy,zz,2))
        return -1
    endif
    ax=dz*vec[0]/vec[2]
    ay=dz*vec[1]/vec[2]
    if(TNField(cfg,vec,xx+ax/2,yy+ay/2,midZ,3))
        return -1
    endif
    bx=dz*vec[0]/vec[2]
    by=dz*vec[1]/vec[2]
    if(TNField(cfg,vec,xx+bx/2,yy+by/2,midZ,4))
        return -1
    endif
    cx=dz*vec[0]/vec[2]
    cy=dz*vec[1]/vec[2]
    if(TNField(cfg,vec,xx+cx,yy+cy,zt,5))
        return -1
    endif
    dx=dz*vec[0]/vec[2]
    dy=dz*vec[1]/vec[2]
    vec[4]=xx+(ax+2*bx+2*cx+dx)/6
    vec[5]=yy+(ay+2*by+2*cy+dy)/6
    vec[6]=zt
    return TNField(cfg,vec,vec[4],vec[5],zt,6)
End

Function TNFieldPlots(cfg)
    Wave cfg
    Wave FieldState,FieldMag,FieldX,FieldY,FieldZ
    Variable ii,jj,zz,az=cfg[%ViewAngle]*pi/180,xx,yy,lastRow=0
    for(ii=0;ii<numpnts(FieldMag);ii+=1)
        zz=400*ii/(numpnts(FieldMag)-1)
        if(TNField(cfg,FieldState,0,0,zz,0))
            Abort "Field interpolation failed on axis."
        endif
        FieldX[ii]=FieldState[0]
        FieldY[ii]=FieldState[1]
        FieldZ[ii]=FieldState[2]
        FieldMag[ii]=FieldState[3]
    endfor
    // Each line has 401 samples. One NaN between lines lifts the pen.
    Variable lineCount=9,pointsPerLine=401,offsetMM
    Variable lineRows=lineCount*pointsPerLine+(lineCount-1)
    Make/O/D/N=(lineRows) LineZ=NaN,LineX=NaN,LineY=NaN
    for(jj=0;jj<lineCount;jj+=1)
        offsetMM=jj-(lineCount-1)/2
        xx=offsetMM*cos(az)
        yy=offsetMM*sin(az)
        for(ii=0;ii<pointsPerLine;ii+=1)
            lastRow=jj*(pointsPerLine+1)+ii
            LineZ[lastRow]=ii
            LineX[lastRow]=xx
            LineY[lastRow]=yy
            if(ii==pointsPerLine-1)
                break
            endif
            if(TNAdvance(cfg,FieldState,xx,yy,ii,ii+1))
                break
            endif
            xx=FieldState[4]
            yy=FieldState[5]
        endfor
    endfor
End

// Eq. 5.22 for a positive proton and a field along +z.
// theta is measured from +x, so theta=atan2(vy,vx). Components also cover zero speed.
Function TNGCenter(xx,yy,vx0,vy0,mag,gx,gy)
    Variable xx,yy,vx0,vy0,mag
    Variable &gx,&gy
    Variable fac=1000*TNMass/(TNCharge*mag)
    gx=xx+fac*vy0
    gy=yy-fac*vx0
End

Function TNPathRow(rowNo,elapsed,xx,yy,zz,vel,mag,volts,muVal,par,turn)
    Variable rowNo,elapsed,xx,yy,zz,vel,mag,volts,muVal,par,turn
    Wave Trail
    Trail[rowNo][0]=elapsed*1e6
    Trail[rowNo][1]=xx
    Trail[rowNo][2]=yy
    Trail[rowNo][3]=zz
    Trail[rowNo][4]=vel
    Trail[rowNo][5]=mag
    Trail[rowNo][6]=volts
    Trail[rowNo][7]=muVal*mag
    Trail[rowNo][8]=par
    Trail[rowNo][9]=volts+muVal*mag+par
    Trail[rowNo][10]=turn
End

// Outcome 1 trapped, 2 upstream, 3 downstream, 0 unresolved.
// A turning trial reverses vz at the last accessible point. Never plot the forbidden trial.
Function TNFollow(cfg,ev,keep)
    Wave cfg,ev
    Variable keep
    Wave vec=FieldState,Faces,PhiZR
    Variable gx,gy,gz=ev[3],vz0=ev[9],vel=vz0,dt,elapsed=0,stepTime,xt,yt,zt,par,trialPar,muVal,totalE
    Variable mag,volts,trialV,ii,up=0,down=0,turn,inside=(gz>Faces[0] && gz<Faces[3])
    ev[10,15]=NaN
    ev[16,19]=0
    ev[20,25]=NaN
    ev[22]=0
    vec[7]=0
    if(TNField(cfg,vec,ev[1],ev[2],gz,1))
        ev[22]=1
        ev[21]=vec[7]
        return 0
    endif
    ev[23]=vec[3]
    dt=cfg[%Periods]*2*pi*TNMass/(TNCharge*vec[3])
    TNGCenter(ev[1],ev[2],ev[7],ev[8],vec[3],gx,gy)
    ev[10]=gx
    ev[11]=gy
    ev[12]=gz
    if(TNField(cfg,vec,gx,gy,gz,2))
        ev[22]=2
        ev[21]=vec[7]
        return 0
    endif
    mag=vec[3]
    volts=Interp2D(PhiZR,gz,sqrt(gx*gx+gy*gy))
    if(numtype(volts))
        ev[22]=7
        ev[21]=vec[7]
        return 0
    endif
    muVal=0.5*TNMass*(ev[7]^2+ev[8]^2)/(TNCharge*mag)
    totalE=ev[6]+volts
    par=0.5*TNMass*vel^2/TNCharge
    ev[24]=muVal
    ev[25]=totalE
    ev[20]=par
    if(keep)
        TNPathRow(0,0,gx,gy,gz,vel,mag,volts,muVal,par,0)
    endif
    if(gz<Faces[0] && vel<0)
        ev[16]=3
    elseif(gz>Faces[3] && vel>0)
        ev[16]=2
    endif
    for(ii=1;ii<=cfg[%MaxSteps] && ev[16]==0;ii+=1)
        zt=gz+1000*dt*vel
        stepTime=dt
        if(zt<=0 || zt>=400)
            zt=max(0,min(400,zt))
            if(vel!=0)
                stepTime=(zt-gz)/(1000*vel)
            endif
        endif
        if(TNAdvance(cfg,vec,gx,gy,gz,zt))
            ev[22]=vec[8]
            break
        endif
        xt=vec[4]
        yt=vec[5]
        trialV=Interp2D(PhiZR,zt,sqrt(xt^2+yt^2))
        trialPar=totalE-trialV-muVal*vec[3]
        if(numtype(trialPar))
            ev[22]=7
            break
        endif
        elapsed+=stepTime
        ev[17]=ii
        ev[20]=min(ev[20],trialPar)
        turn=trialPar<0
        if(turn)
            if(vel>0)
                up+=1
            else
                down+=1
            endif
            vel=-vel
            if(up && down)
                ev[16]=1
            elseif(up+down==1 && ev[3]<Faces[0] && vz0>0)
                ev[16]=3
            elseif(up+down==1 && ev[3]>Faces[3] && vz0<0)
                ev[16]=2
            endif
        else
            gx=xt
            gy=yt
            gz=zt
            mag=vec[3]
            volts=trialV
            par=trialPar
            vel=(vel<0 ? -1 : 1)*sqrt(2*par*TNCharge/TNMass)
            if(gz<=0 || (inside && gz<Faces[0]))
                ev[16]=3
            elseif(gz>=400 || (inside && gz>Faces[3]))
                ev[16]=2
            endif
        endif
        if(keep)
            TNPathRow(ii,elapsed,gx,gy,gz,vel,mag,volts,muVal,par,turn)
        endif
    endfor
    ev[13]=gx
    ev[14]=gy
    ev[15]=gz
    ev[18]=up
    ev[19]=down
    ev[21]=vec[7]
    if(ev[16]==0 && ev[22]==0)
        ev[22]=8
    endif
    return ev[16]
End

Function TNDrawEvent(cfg,ev,peakVal)
    Wave cfg,ev
    Variable peakVal
    Wave BeamStats,RecoilPDF
    Variable ri=0,rr,zz,az,ke,ct,trans,speed,tries
    zz=cfg[%StartZ]+(cfg[%EndZ]-cfg[%StartZ])*0.5*(1+enoise(1,3))
    if(cfg[%Beam])
        Wave BeamR,BeamPDF
        tries=0
        do
            ri=0.5*(1+enoise(1,3))*BeamStats[3]
            tries+=1
            if(tries>100000)
                Abort "Beam sampling failed. Inspect the radial distribution."
            endif
        while(0.5*(1+enoise(1,3))*BeamStats[7]>=interp(ri,BeamR,BeamPDF))
    endif
    rr=ri*(1+(cfg[%PlaneZ]-zz)*tan(TNTheta(cfg))/cfg[%RadiusOne])
    az=pi*(1+enoise(1,3))
    do
        ke=0.5*(1+enoise(1,3))*751
    while(0.5*(1+enoise(1,3))*peakVal>=RecoilPDF(ke))
    ct=enoise(1,3)
    speed=sqrt(2*TNCharge*ke/TNMass)
    trans=speed*sqrt(max(0,1-ct^2))
    ev[1]=rr*cos(az)
    ev[2]=rr*sin(az)
    ev[3]=zz
    ev[4]=ri
    ev[5]=rr
    ev[6]=ke
    az=pi*(1+enoise(1,3))
    ev[7]=trans*cos(az)
    ev[8]=trans*sin(az)
    ev[9]=speed*ct
End
// The working waves are overwritten on each run. History holds one row per
// physical calculation, including the reference runs in a length scan.
Function/S TNGroupIDs(firstID,countID)
    Variable firstID,countID
    String ids=""
    Variable ii
    for(ii=0;ii<countID;ii+=1)
        if(ii)
            ids+=","
        endif
        ids+=num2istr(firstID+ii)
    endfor
    return ids
End

Function TNBeginBatch()
    NVAR historyRows,batchStart
    batchStart=historyRows
End

Function TNRecord(cfg,counts,kindID,modelID,pointID,retained)
    Wave cfg,counts
    Variable kindID,modelID,pointID,retained
    NVAR historyRows,batchStart
    SVAR imageOrigin,fieldOrigin,beamID
    Wave Plan,PhiZR
    Wave Faces,LengthMM,GapMM,LowZ,HighZ,BeamStats,Regions,FailureCounts
    Variable rowID=historyRows,nd=cfg[%Ends],ng=cfg[%Central],doorID=cfg[%Door],mirrorID=doorID+nd+ng
    Variable jj,kk,ndim=TNCount(cfg),nowSec=DateTime,untrapped=counts[2]+counts[3]
    String fields="RunID;BatchID;PointID;CaseID;Vertices;Trapped;Untrapped;Unresolved;Efficiency;EfficiencyPct;StdError;Complete;Upstream;Downstream;LowerBound;UpperBound;"
    fields+="DoorFirst;DoorLast;GroundFirst;GroundLast;MirrorFirst;MirrorLast;FirstDoorLow_mm;FirstDoorHigh_mm;FirstDoorCenter_mm;FirstMirrorLow_mm;FirstMirrorHigh_mm;FirstMirrorCenter_mm;"
    fields+="DoorLow_mm;DoorHigh_mm;MirrorLow_mm;MirrorHigh_mm;CentralLow_mm;CentralHigh_mm;WellWidth_mm;Angle_mrad;EventsRetained;Finished_s;Factor;FactorSE;Delta1;DeltaSE;StepDelta;StepSE;FromCase;SubtractCase;FitP;Residual;ResidualSE;HistoricalSE;"
    fields+="BeamCenterX_px;BeamCenterY_px;OmittedFraction;SourceLimit_mm;OffsetAt00;SlopeX_px;SlopeY_px;PeakPDF;BkgPixels;ImageNx;ImageNy;"
    fields+="BadBirth;BadCenter;BadRK2;BadRK3;BadRK4;BadEndpoint;BadEnergy;StepLimit;"
    fields+="CountSE;WellCenter_mm;DoorWidth_mm;MirrorWidth_mm;GroundSpan_mm;GroundMetal_mm;ModelOverLine;RatioSE;"
    fields+="BatchSeed;RngFraction;Angle_rad;AxisCenter_V;Minimum_V;Kstep_per_mm;Kmax_per_mm;TailModes;WellLow_mm;WellHigh_mm;"
    String tags="Trap;Configuration;DoorIDs;GroundIDs;MirrorIDs;Calculation;Stack;Source;Magnet;Subtraction;Stopping;FinishedLocal;Image;Version;Dynamics;Domain;Probability;Statistics;FieldSet;ImageID;SeedPolicy;Generator;"
    if(counts[4]!=counts[0]+counts[1]+untrapped)
        Abort "The four classifications do not sum to the number of vertices."
    endif
    Variable firstSetting=ItemsInList(fields)
    fields+=TNKeys
    Variable firstLength=ItemsInList(fields)
    for(jj=1;jj<=16;jj+=1)
        fields+="E"+num2istr(jj)+"_mm;Gap"+num2istr(jj)+"_mm;"
    endfor
    Variable firstBox=ItemsInList(fields)
    for(jj=1;jj<=8;jj+=1)
        for(kk=0;kk<4;kk+=1)
            fields+="Box"+num2istr(jj)+StringFromList(kk,"Xmin;Xmax;Ymin;Ymax;")+";"
        endfor
    endfor
    if(!rowID)
        Make/O/D/N=(1,ItemsInList(fields)) HistoryValues
        Make/O/T/N=(1,ItemsInList(tags)) HistoryNames
        TNLabels(HistoryValues,1,fields)
        for(jj=0;jj<ItemsInList(tags);jj+=1)
            SetDimLabel 1,jj,$(StringFromList(jj,tags)),HistoryNames
        endfor
    endif
    Wave hist=HistoryValues
    Wave/T descW=HistoryNames
    if(DimSize(hist,1)!=ItemsInList(fields) || DimSize(descW,1)!=ItemsInList(tags))
        Abort "The history layout changed. Start a fresh experiment."
    endif
    Redimension/N=(rowID+1,-1) hist
    Redimension/N=(rowID+1,-1) descW
    hist[rowID][]=NaN
    descW[rowID][]=""
    descW[rowID][0]=SelectString(cfg[%Family]==3,"Mark II","Mark III")
    descW[rowID][1]=num2istr(nd)+"-"+num2istr(ng)+"-"+num2istr(nd)
    descW[rowID][2]=TNGroupIDs(doorID,nd)
    descW[rowID][3]=TNGroupIDs(doorID+nd,ng)
    descW[rowID][4]=TNGroupIDs(mirrorID,nd)
    descW[rowID][5]=StringFromList(kindID,"Sample;Length;Position;Repeat;Field and beam;Chapter 5;Ideal reference;")
    descW[rowID][6]=StringFromList(cfg[%Dimensions],"Nominal;Nico 2005;Individual;")
    descW[rowID][7]=StringFromList(cfg[%Beam]*(1+cfg[%Diverge]),"Line;Parallel image;Divergent image;")
    descW[rowID][8]=SelectString(cfg[%Field],"Uniform","Field map")
    descW[rowID][9]="Not used"
    descW[rowID][10]=SelectString(cfg[%StopRule],"Vertices","Trapped")
    descW[rowID][11]=Secs2Date(nowSec,-2)+" "+Secs2Time(nowSec,3)
    descW[rowID][13]="1.3.2 demo"
    descW[rowID][14]="Nachtmann recoil, guiding center RK4"
    descW[rowID][15]="Strict grid, no extrapolation"
    descW[rowID][16]="Line"
    descW[rowID][17]=SelectString(cfg[%StopRule],"Binomial SE","Fixed trapped delta SE")
    if(cfg[%Field])
        descW[rowID][18]="BL2Bfield00.txt; BL2Bfield01.txt; BL2Bfield02.txt; BL2Bfield03.txt; BL2Bfield04.txt; BL2Bfield05.txt; BL2Bfield06.txt; BL2Bfield07.txt; BL2Bfield08.txt"
    endif
    hist[rowID][0]=rowID+1
    hist[rowID][1]=batchStart+1
    hist[rowID][2]=pointID
    hist[rowID][3]=modelID
    hist[rowID][4]=counts[4]
    hist[rowID][5]=counts[1]
    hist[rowID][6]=untrapped
    hist[rowID][7]=counts[0]
    hist[rowID][8]=counts[8]
    hist[rowID][9]=100*counts[8]
    hist[rowID][10]=counts[9]
    hist[rowID][11]=counts[7]
    hist[rowID][12,13]=counts[q-10]
    hist[rowID][14,15]=counts[q-9]
    hist[rowID][16]=doorID
    hist[rowID][17]=doorID+nd-1
    hist[rowID][18]=doorID+nd
    hist[rowID][19]=mirrorID-1
    hist[rowID][20]=mirrorID
    hist[rowID][21]=mirrorID+nd-1
    hist[rowID][22]=LowZ[doorID-1]
    hist[rowID][23]=HighZ[doorID-1]
    hist[rowID][24]=(LowZ[doorID-1]+HighZ[doorID-1])/2
    hist[rowID][25]=LowZ[mirrorID-1]
    hist[rowID][26]=HighZ[mirrorID-1]
    hist[rowID][27]=(LowZ[mirrorID-1]+HighZ[mirrorID-1])/2
    hist[rowID][28,29]=Faces[q-26]
    hist[rowID][30,31]=Faces[q-30]
    hist[rowID][32]=LowZ[mirrorID-2]
    hist[rowID][33]=HighZ[doorID+nd-1]
    hist[rowID][34]=Faces[2]-Faces[1]
    hist[rowID][35]=1000*TNTheta(cfg)
    hist[rowID][36]=retained
    hist[rowID][37]=nowSec
    if(cfg[%Beam])
        Wave InputImage,BgFit
        descW[rowID][9]=StringFromList(cfg[%Background],"Border plane;Level;None;Region plane;Region mean;")
        descW[rowID][12]=ReplaceString("\t",ReplaceString("\r",ReplaceString("\n",imageOrigin," ")," ")," ")
        descW[rowID][16]=SelectString(cfg[%Weighting],"Circular mean","Annular area")
        hist[rowID][50,57]=BeamStats[q-50]
        hist[rowID][58]=BgFit[3]
        hist[rowID][59]=DimSize(InputImage,0)
        hist[rowID][60]=DimSize(InputImage,1)
        if(cfg[%Background]>=3)
            hist[rowID][firstBox,firstBox+31]=Regions[floor((q-firstBox)/4)][mod(q-firstBox,4)]
        endif
    endif
    hist[rowID][61,68]=FailureCounts[q-61]
    if(counts[7])
        hist[rowID][69]=sqrt(counts[1])/counts[4]
    endif
    hist[rowID][70]=(Faces[2]+Faces[1])/2
    hist[rowID][71]=Faces[3]-Faces[2]
    hist[rowID][72]=Faces[1]-Faces[0]
    hist[rowID][73]=HighZ[doorID+nd-1]-LowZ[mirrorID-2]
    hist[rowID][74]=sum(LengthMM,doorID+nd-1,mirrorID-2)
    descW[rowID][19]=SelectString(cfg[%Beam],"None",beamID)
    descW[rowID][20]=SelectString(cfg[%SeedMode],"Fixed","Random")
    descW[rowID][21]="Xoshiro256**"
    hist[rowID][77]=Plan[%Seed]
    hist[rowID][78]=cfg[%Seed]/1073741824
    hist[rowID][79]=TNTheta(cfg)
    hist[rowID][80]=Interp2D(PhiZR,hist[rowID][70],0)
    hist[rowID][81]=WaveMin(PhiZR)
    hist[rowID][82]=0.005
    hist[rowID][83]=32
    hist[rowID][84]=16
    hist[rowID][85,86]=Faces[q-84]
    hist[rowID][firstSetting,firstLength-1]=cfg[q-firstSetting]
    if(cfg[%Beam])
        hist[rowID][%CenterX]=BeamStats[0]
        hist[rowID][%CenterY]=BeamStats[1]
    endif
    for(jj=0;jj<ndim;jj+=1)
        hist[rowID][firstLength+2*jj]=LengthMM[jj]
        hist[rowID][firstLength+2*jj+1]=GapMM[jj]
    endfor
    historyRows+=1
End

// Link the derived result to the correct model after a scan has finished.
Function TNFinishBatch()
    NVAR batchStart,historyRows,scanType,scanned
    Wave hist=HistoryValues
    Variable ii,idx
    if(scanned)
        Wave/Z ScanData,CaseData,ModelPairs
        for(ii=batchStart;ii<historyRows;ii+=1)
            idx=hist[ii][2]-1
            if(scanType==4)
                hist[ii][38,39]=CaseData[idx][q-19]
                hist[ii][40,41]=CaseData[idx][q-23]
                hist[ii][42,43]=CaseData[idx][q-15]
                hist[ii][44]=CaseData[idx][30]
                hist[ii][45]=CaseData[idx][26]
                hist[ii][49]=CaseData[idx][29]
            elseif(scanType==3)
                hist[ii][38,39]=ModelPairs[idx][q-24]
                hist[ii][75,76]=ModelPairs[idx][q-63]
            elseif(scanType!=0 || mod(ii-batchStart,2)==0)
                hist[ii][38,39]=ScanData[idx][q-15]
                hist[ii][46,48]=ScanData[idx][q-17]
                hist[ii][49]=ScanData[idx][25]
            endif
        endfor
    endif
End

// Copy an interval so editing a displayed cell cannot corrupt the run ledger.
Function TNRows(firstRow)
    Variable firstRow
    NVAR historyRows
    if(historyRows<=firstRow)
        Abort "No calculations have been recorded yet."
    endif
    Wave HistoryValues
    Wave/T HistoryNames
    Variable nn=historyRows-firstRow,nv=DimSize(HistoryValues,1),nt=DimSize(HistoryNames,1),ii
    Make/O/D/N=(nn,nv) RunValues=HistoryValues[firstRow+p][q]
    Make/O/T/N=(nn,nt) RunLabels=HistoryNames[firstRow+p][q]
    for(ii=0;ii<nv;ii+=1)
        SetDimLabel 1,ii,$(GetDimLabel(HistoryValues,1,ii)),RunValues
    endfor
    for(ii=0;ii<nt;ii+=1)
        SetDimLabel 1,ii,$(GetDimLabel(HistoryNames,1,ii)),RunLabels
    endfor
End

Function TNHistoryView(exportIt)
    Variable exportIt
    TNRows(0)
    Wave RunValues
    Wave/T RunLabels
    if(exportIt==1)
        TNExportLog("",1)
    elseif(exportIt==2)
        KillWindow/Z TNDetails
        Duplicate/O RunValues,DetailNumbers
        Duplicate/O RunLabels,DetailNames
        Edit/K=1/N=TNDetails/W=(35,75,1135,562) DetailNames.ld,DetailNumbers.ld as "Simulation details  |  One row per calculation"
        ModifyTable width=135,sigDigits=12
    else
        KillWindow/Z TNHistory
        Variable nn=DimSize(RunValues,0)
        Make/O/T/N=(nn,6) IdentityCopy
        SetDimLabel 1,0,Trap,IdentityCopy
        SetDimLabel 1,1,DoorIDs,IdentityCopy
        SetDimLabel 1,2,MirrorIDs,IdentityCopy
        IdentityCopy[][0]=RunLabels[p][0]
        IdentityCopy[][1]=RunLabels[p][2]
        IdentityCopy[][2]=RunLabels[p][4]
        SetDimLabel 1,3,GroundIDs,IdentityCopy
        SetDimLabel 1,4,ImageID,IdentityCopy
        SetDimLabel 1,5,SeedPolicy,IdentityCopy
        IdentityCopy[][3]=RunLabels[p][3]
        IdentityCopy[][4]=RunLabels[p][19]
        IdentityCopy[][5]=RunLabels[p][20]
        Make/O/D/N=(nn,23) HistoryCopy
        TNLabels(HistoryCopy,1,"Run;Grounded;Door_V;Mirror_V;Vertices;Trapped;Escaped;Unresolved;Efficiency_pct;SE_pct;Batch;CaseID;Seed;Angle_mrad;DoorLow_mm;DoorHigh_mm;MirrorLow_mm;MirrorHigh_mm;CentralLow_mm;CentralHigh_mm;FirstDoorCenter_mm;AxisCenter_V;Minimum_V;")
        HistoryCopy[][0]=RunValues[p][0]
        HistoryCopy[][1]=RunValues[p][19]-RunValues[p][18]+1
        HistoryCopy[][2]=RunValues[p][%DoorV]
        HistoryCopy[][3]=RunValues[p][%MirrorV]
        HistoryCopy[][4,7]=RunValues[p][q]
        HistoryCopy[][8]=RunValues[p][9]
        HistoryCopy[][9]=100*RunValues[p][10]
        HistoryCopy[][10]=RunValues[p][1]
        HistoryCopy[][11]=RunValues[p][3]
        HistoryCopy[][12]=RunValues[p][%Seed]
        HistoryCopy[][13]=RunValues[p][35]
        HistoryCopy[][14,19]=RunValues[p][q+14]
        HistoryCopy[][20]=RunValues[p][24]
        HistoryCopy[][21,22]=RunValues[p][q+59]
        Edit/K=1/N=TNHistory/W=(25,60,1150,535) IdentityCopy.ld,HistoryCopy.ld as "Run history  |  Efficiency and its standard error in percent"
        ModifyTable width=85,sigDigits=10
    endif
End

// Text headers and numeric fields travel together when the TSV is opened in a spreadsheet.
Function TNExportLog(destination,askUser)
    String destination
    Variable askUser
    Wave RunValues
    Wave/T RunLabels
    Variable nn=DimSize(RunValues,0),nv=DimSize(RunValues,1),nt=DimSize(RunLabels,1),ii,jj
    String singleValue
    Make/O/T/N=(nn,nt+nv) ExportRows
    for(jj=0;jj<nt;jj+=1)
        SetDimLabel 1,jj,$(GetDimLabel(RunLabels,1,jj)),ExportRows
        ExportRows[][jj]=RunLabels[p][jj]
    endfor
    for(jj=0;jj<nv;jj+=1)
        SetDimLabel 1,(nt+jj),$(GetDimLabel(RunValues,1,jj)),ExportRows
        for(ii=0;ii<nn;ii+=1)
            sprintf singleValue,"%.17g",RunValues[ii][jj]
            ExportRows[ii][nt+jj]=singleValue
        endfor
    endfor
    if(askUser)
        Save/J/I/U={0,0,1,0}/M="\n" ExportRows
    else
        Save/J/U={0,0,1,0}/M="\n" ExportRows as destination
    endif
End


Function TNBuild()
    Wave Plan,BeamStats
    NVAR prepared,modelRevision,stampRevision
    prepared=0
    TNValidate(Plan)
    TNStack(Plan)
    BeamStats=0
    if(Plan[%Beam])
        TNBeam(Plan)
        // Record the center used for this build, including a refit after a crop.
        Plan[%CenterX]=BeamStats[0]
        Plan[%CenterY]=BeamStats[1]
    endif
    TNPotential(Plan)
    TNFieldPlots(Plan)
    Wave/Z oldSpectrum=RecoilPDF
    if(!WaveExists(oldSpectrum))
        TNRecoil()
    endif
    Duplicate/O Plan,Applied
    if(Plan[%Dimensions]==2)
        Wave dims=$TNDimName(Plan)
        Duplicate/O dims,UsedDims
    endif
    TNStackPlot()
    stampRevision=modelRevision
    prepared=1
End

Function TNCurrent()
    NVAR prepared,stampRevision,modelRevision
    if(!prepared || stampRevision!=modelRevision)
        return 0
    endif
    Wave Plan,Applied
    Variable ii
    for(ii=0;ii<numpnts(Plan);ii+=1)
        if(Plan[ii]!=Applied[ii])
            return 0
        endif
    endfor
    if(Plan[%Dimensions]==2)
        Wave dims=$TNDimName(Plan),UsedDims
        if(DimSize(dims,0)!=TNCount(Plan) || DimSize(dims,1)!=3)
            return 0
        endif
        for(ii=0;ii<TNCount(Plan);ii+=1)
            if(dims[ii][0]!=UsedDims[ii][0] || dims[ii][1]!=UsedDims[ii][1] || dims[ii][2]!=UsedDims[ii][2])
                return 0
            endif
        endfor
    endif
    return 1
End

Function TNProgress(msg)
    String msg
    SVAR notice
    notice=msg
    // Test samples have their own status. Keep the active simulation in the panel.
    if(WinType("TNPanel") && cmpstr(GetDataFolder(0),"TestBench")!=0)
        TitleBox noteLine,win=TNPanel,title=msg
        DoUpdate
    endif
End

// Every sampled vertex contributes one row, including unsupported positions and timeouts.
Function TNSample(cfg,outcome,storeRows)
    Wave cfg,outcome
    Variable storeRows
    Wave RecoilPDF
    String progressText
    Variable peakVal=WaveMax(RecoilPDF),ii=0,code,capacity=min(8192,cfg[%Goal]),target=cfg[%Goal]
    Variable nmax=cfg[%StopRule] ? cfg[%Ceiling] : target
    Make/FREE/D/N=(ItemsInList(TNHeaders)) ev
    if(storeRows)
        Make/O/D/N=(capacity,numpnts(ev)) Events
        TNLabels(Events,1,TNHeaders)
    endif
    Make/O/D/N=8 FailureCounts=0
    outcome=0
    SetRandomSeed (cfg[%Seed]/1073741824)
    do
        ev[0]=ii+1
        TNDrawEvent(cfg,ev,peakVal)
        code=TNFollow(cfg,ev,0)
        outcome[code]+=1
        if(!code && ev[22]>=1 && ev[22]<=8)
            FailureCounts[ev[22]-1]+=1
        endif
        if(storeRows)
            if(ii>=capacity)
                capacity=min(nmax,capacity+max(8192,ceil(capacity/2)))
                Redimension/N=(capacity,-1) Events
            endif
            Events[ii][]=ev[q]
        endif
        ii+=1
        if(mod(ii,5000)==0)
            sprintf progressText,"Vertices   %.0f      Trapped   %.0f      Unresolved   %.0f",ii,outcome[1],outcome[0]
            TNProgress(progressText)
        endif
        if(cfg[%StopRule] && (outcome[1]>=target || outcome[0]>0))
            break
        endif
    while(ii<nmax)
    outcome[4]=ii
    outcome[5]=outcome[1]/ii
    outcome[6]=(outcome[1]+outcome[0])/ii
    outcome[7]=outcome[0]==0 && (!cfg[%StopRule] || outcome[1]==target)
    outcome[8]=outcome[7] ? outcome[5] : NaN
    outcome[9]=sqrt(outcome[8]*(1-outcome[8])/ii)
    if(storeRows)
        Redimension/N=(ii,-1) Events
    endif
End

Function TNHistograms()
    Wave Events,Totals
    Variable nn=DimSize(Events,0),ii,ix,iy,ir,ie,nt=0,nu=0,nx=min(50000,nn),stepR=0.1
    Variable bound=8
    for(ii=0;ii<nn;ii+=1)
        bound=max(bound,ceil(Events[ii][5]+0.01))
    endfor
    stepR=max(stepR,bound/200)
    Make/O/D/N=(1+floor(bound/stepR)) RadiusCounts=0
    Make/O/D/N=151 EnergyCounts=0
    Make/O/D/N=(161,161) BirthXY=0
    Make/O/D/N=(nx) BornZ,BornR,TrappedZ=NaN,TrappedR=NaN,LostZ=NaN,LostR=NaN
    Make/O/D/N=(nx,3) Cloud
    Make/O/D/N=(nx) BirthX,BirthY,UnknownZ=NaN,UnknownR=NaN
    SetScale/P x (stepR/2),stepR,"",RadiusCounts
    SetScale/P x 2.5,5,"",EnergyCounts
    SetScale/I x (-bound),bound,"",BirthXY
    SetScale/I y (-bound),bound,"",BirthXY
    for(ii=0;ii<nn;ii+=1)
        ir=floor(Events[ii][5]/stepR)
        ie=floor(Events[ii][6]/5)
        ix=round(80+80*Events[ii][1]/bound)
        iy=round(80+80*Events[ii][2]/bound)
        RadiusCounts[ir]+=1
        EnergyCounts[ie]+=1
        BirthXY[ix][iy]+=1
        if(ii<nx)
            Cloud[ii][]=Events[ii][1+q]
            BirthX[ii]=Events[ii][1]
            BirthY[ii]=Events[ii][2]
            if(Events[ii][16]==0)
                UnknownZ[ii]=Events[ii][3]
                UnknownR[ii]=Events[ii][5]
            endif
            BornZ[ii]=Events[ii][3]
            BornR[ii]=Events[ii][5]
        endif
        if(ii<nx && Events[ii][16]==1)
            TrappedZ[nt]=Events[ii][3]
            TrappedR[nt]=Events[ii][5]
            nt+=1
        elseif(ii<nx && Events[ii][16]>=2)
            LostZ[nu]=Events[ii][3]
            LostR[nu]=Events[ii][5]
            nu+=1
        endif
    endfor
    Wave EndR,DoorR
    EndR={0,1,1,0,0}
    EndR*=max(1,ceil(WaveMax(BornR)))
    DoorR=EndR[p]
    if(sum(EnergyCounts)!=nn || sum(RadiusCounts)!=nn || Totals[0]+Totals[1]+Totals[2]+Totals[3]!=nn)
        Abort "The event ledger and histograms do not balance."
    endif
End

Function TNReplay()
    NVAR picked,hasPath
    Wave Plan,Events
    hasPath=0
    if(!TNInt(picked,1,DimSize(Events,0)))
        Abort "Select an event ID from the current event table."
    endif
    Make/FREE/D/N=(ItemsInList(TNHeaders)) ev=Events[picked-1][p]
    Make/O/D/N=(Plan[%MaxSteps]+1,11) Trail
    TNLabels(Trail,1,"Time_us;X_mm;Y_mm;Z_mm;Vz_m_s;B_T;Phi_V;Transverse_eV;Parallel_eV;Total_eV;Reflection;")
    TNFollow(Plan,ev,1)
    if(ev[16]!=Events[picked-1][16] || ev[17]!=Events[picked-1][17] || ev[22]!=Events[picked-1][22])
        Abort "The replay differs from the retained event. Rebuild the model."
    endif
    if(numtype(ev[13]))
        Abort "This event has no valid initial guiding center. See its failure code."
    endif
    Variable npth=1+ev[17]
    Redimension/N=(npth,-1) Trail
    Make/O/D/N=(npth) TimeUS=Trail[p][0],FlightZ=Trail[p][3],ParallelE=Trail[p][8],TransverseE=Trail[p][7],PotentialE=Trail[p][6],TotalETrace=Trail[p][9]
    Make/O/D/N=(npth) LongSpeed=Trail[p][4],PerpSpeed=sqrt(2*Trail[p][7]*TNCharge/TNMass)
    Make/O/D/N=(npth) KineticE=Trail[p][7]+Trail[p][8]
    Make/O/D/N=(npth,3) TrackXYZ=Trail[p][q+1]
    hasPath=1
End

Function TNRun()
    NVAR ran,picked,hasPath,caseNo
    Wave Plan
    ran=0
    hasPath=0
    TNBuild()
    Make/O/D/N=10 Totals
    TNLabels(Totals,0,"Unknown;Trapped;Upstream;Downstream;Vertices;PLow;PHigh;Complete;Fraction;StdError;")
    if(!Plan[%CountsOnly] && (Plan[%Goal]>10000000 || (Plan[%StopRule] && Plan[%Ceiling]>10000000)))
        Abort "Choose Counts only in Study or reduce the event limit to ten million."
    endif
    TNBeginBatch()
    TNSample(Plan,Totals,!Plan[%CountsOnly])
    TNRecord(Plan,Totals,0,caseNo,1,!Plan[%CountsOnly])
    if(!Plan[%CountsOnly])
        TNHistograms()
        ran=1
    else
        ran=2
    endif
    picked=1
    if(!Totals[7])
        TNProgress("Incomplete sample. Inspect the failure codes or vertex ceiling. No point estimate reported.")
    else
        if(ran==2)
            TNProgress("Counts only   /   "+num2str(Totals[4])+" vertices   /   see Run history")
            return 0
        endif
        TNProgress("Completed   /   "+num2istr(Totals[4])+" vertices   /   every event retained")
    endif
End

Function TNScan(modeNo)
    Variable modeNo
    Wave Plan,BeamStats,Faces
    NVAR scanned,scanType,caseNo,prepared,ran,hasPath
    Variable lo=Plan[%ScanFirst],hi=Plan[%ScanLast],ii,nn=hi-lo+1,cc,ng,dd,fac,failCount=0
    Variable baseN=Plan[%Central],doorNo=Plan[%Door],maxPos=TNCount(Plan)-2*Plan[%Ends]-baseN+1
    if(modeNo==1)
        lo=1
        hi=maxPos
        nn=hi
    endif
    if(modeNo==2)
        lo=1
        hi=Plan[%ScanLast]
        nn=hi
    endif
    if(!TNInt(lo,1,16) || !TNInt(hi,lo,modeNo==2 ? 1000 : 16))
        Abort "Check the scan endpoints."
    endif
    TNValidate(Plan)
    if(modeNo==0 && hi>TNCount(Plan)-2*Plan[%Ends]-doorNo+1)
        Abort "The final length does not fit at this door position."
    endif
    scanned=0
    ran=0
    hasPath=0
    TNBuild()
    prepared=0
    TNBeginBatch()
    scanType=modeNo
    Make/O/D/N=(nn,ItemsInList(TNScanKeys)) ScanData=NaN
    TNLabels(ScanData,1,TNScanKeys)
    Make/FREE/D/N=10 actual,ideal
    Duplicate/FREE Plan,cfg,baseline
    for(ii=0;ii<nn;ii+=1)
        cc=lo+ii
        ng=modeNo==0 ? cc : baseN
        dd=modeNo==1 ? cc : doorNo
        cfg[%Central]=ng
        cfg[%Door]=dd
        cfg[%Seed]=1+mod(Plan[%Seed]-1+2*ii,1000000000)
        TNProgress("Scan   "+num2istr(ii+1)+" of "+num2istr(nn)+"    /    selected model")
        TNValidate(cfg)
        TNStack(cfg)
        TNPotential(cfg)
        TNSample(cfg,actual,0)
        TNRecord(cfg,actual,1+modeNo,caseNo,ii+1,0)
        ScanData[ii][0]=modeNo==1 ? dd+cfg[%Ends] : cc
        ScanData[ii][1]=ng
        ScanData[ii][2]=dd
        ScanData[ii][3]=dd+cfg[%Ends]
        ScanData[ii][4,7]=Faces[q-4]
        ScanData[ii][8]=cfg[%Seed]
        ScanData[ii][9]=actual[4]
        ScanData[ii][10]=actual[1]
        ScanData[ii][11]=actual[2]
        ScanData[ii][12]=actual[3]
        ScanData[ii][13]=actual[0]
        TNScanStats(ScanData,ii,actual)
        ScanData[ii][26]=caseNo
        ScanData[ii][27]=BeamStats[2]
        ScanData[ii][28]=TNTheta(cfg)
        ScanData[ii][%Complete]=actual[7]
        failCount+=!actual[7]
        if(modeNo!=0)
            continue
        endif
        baseline=cfg[p]
        if(cfg[%IdealGoal]>0)
            baseline[%Goal]=cfg[%IdealGoal]
        endif
        baseline[%Field]=0
        baseline[%Beam]=0
        baseline[%Diverge]=0
        baseline[%Dimensions]=0
        baseline[%Seed]=1+mod(cfg[%Seed],1000000000)
        TNProgress("Scan   "+num2istr(ii+1)+" of "+num2istr(nn)+"    /    ideal model")
        TNStack(baseline)
        TNPotential(baseline)
        TNSample(baseline,ideal,0)
        TNRecord(baseline,ideal,6,1,ii+1,0)
        ScanData[ii][%IdealComplete]=ideal[7]
        ScanData[ii][18]=baseline[%Seed]
        ScanData[ii][19]=ideal[4]
        ScanData[ii][20]=ideal[1]
        ScanData[ii][21]=ideal[0]
        ScanData[ii][22]=ideal[8]
        if(ideal[7] && actual[7] && ideal[1]>0 && actual[1]>0)
            fac=ideal[8]/actual[8]
            ScanData[ii][23]=fac
            ScanData[ii][24]=fac*sqrt((1-ideal[8])/ideal[1]+(1-actual[8])/actual[1])
            ScanData[ii][25]=fac*sqrt(1/ideal[1]+1/actual[1]+1/ideal[4]+1/actual[4])
        else
            failCount+=1
        endif
    endfor
    TNBuild()
    Make/O/D/N=(nn) ScanX=ScanData[p][0],ScanP=ScanData[p][16],ScanSD=ScanData[p][17]
    Make/O/D/N=(nn) Correction=ScanData[p][23],CorrSD=ScanData[p][24],FitLine=NaN,Deviation=NaN
    Make/O/D/N=(nn) ResidualSD=NaN
    Variable jj,weightVal,varianceVal
    Variable avgX=mean(ScanX),avgP=mean(ScanP),slopeVal=0,den=0
    if(!failCount && nn>1)
        for(ii=0;ii<nn;ii+=1)
            slopeVal+=(ScanX[ii]-avgX)*(ScanP[ii]-avgP)
            den+=(ScanX[ii]-avgX)^2
        endfor
        FitLine=avgP+slopeVal/den*(ScanX[p]-avgX)
        Deviation=ScanP[p]-FitLine[p]
        // Propagate independent scan variances through the residuals of the same fit.
        for(ii=0;ii<nn;ii+=1)
            varianceVal=0
            for(jj=0;jj<nn;jj+=1)
                weightVal=(ii==jj)-1/nn-(ScanX[ii]-avgX)*(ScanX[jj]-avgX)/den
                varianceVal+=(weightVal*ScanSD[jj])^2
            endfor
            ResidualSD[ii]=sqrt(varianceVal)
        endfor
        ScanData[][%LinearFit]=FitLine[p]
        ScanData[][%Residual]=Deviation[p]
        ScanData[][%ResidualSE]=ResidualSD[p]
    endif
    Make/O/D/N=(nn) ScanN=ScanData[p][9],ScanT=ScanData[p][10]
    scanned=1
    if(failCount)
        TNProgress("Some results are undefined. Inspect the scan table before using the factors.")
    else
        TNProgress("Scan complete. Each row records its geometry and independent seed.")
    endif
End

// Compare the four source and field combinations without changing electrode dimensions.
Function TNCompare()
    Wave Plan,BeamStats
    NVAR prepared,scanned,scanType,hasField,hasImage
    Variable lo=Plan[%ScanFirst],hi=Plan[%ScanLast],ii,jj,kk=0,p0,t0,ratioVal,missing=0
    if(!hasField || !hasImage)
        Abort "Load both the field tables and the beam image before comparing models."
    endif
    if(!TNInt(lo,1,16) || !TNInt(hi,lo,TNCount(Plan)-2*Plan[%Ends]-Plan[%Door]+1))
        Abort "The requested lengths do not fit at this door position."
    endif
    TNBuild()
    prepared=0
    Duplicate/FREE Plan,cfg
    cfg[%Beam]=1
    TNValidate(cfg)
    TNBeam(cfg)
    TNBeginBatch()
    Make/O/D/N=8 CompareBeam=BeamStats[p]
    Make/FREE/D/N=10 outcome
    Make/O/D/N=(4*(hi-lo+1),17) ModelPairs=NaN
    TNLabels(ModelPairs,1,"Grounded;Map;Image;Theta_rad;SeedRun;Vertices;Trapped;Upstream;Downstream;Unknown;Fraction;SE;ModelOverLine;RatioSE;LineOverModel;InverseSE;Omitted;")
    for(ii=lo;ii<=hi;ii+=1)
        cfg[%Central]=ii
        TNStack(cfg)
        TNPotential(cfg)
        for(jj=0;jj<4;jj+=1)
            cfg[%Field]=floor(jj/2)
            cfg[%Beam]=mod(jj,2)
            cfg[%Seed]=1+mod(Plan[%Seed]-1+kk,1000000000)
            TNProgress("Comparing models    /    "+num2istr(ii)+" grounded    /    combination "+num2istr(jj+1)+" of 4")
            TNSample(cfg,outcome,0)
            TNRecord(cfg,outcome,4,0,kk+1,0)
            ModelPairs[kk][0]=ii
            ModelPairs[kk][1]=cfg[%Field]
            ModelPairs[kk][2]=cfg[%Beam]
            ModelPairs[kk][3]=TNTheta(cfg)
            ModelPairs[kk][4]=cfg[%Seed]
            ModelPairs[kk][5]=outcome[4]
            ModelPairs[kk][6,8]=outcome[q-5]
            ModelPairs[kk][9]=outcome[0]
            ModelPairs[kk][10,11]=outcome[q-2]
            ModelPairs[kk][16]=cfg[%Beam] ? BeamStats[2] : 0
            if(jj==0)
                p0=outcome[8]
                t0=outcome[1]
            endif
            if(p0>0 && outcome[8]>0 && !numtype(p0+outcome[8]))
                ratioVal=outcome[8]/p0
                ModelPairs[kk][12]=ratioVal
                ModelPairs[kk][13]=jj==0 ? 0 : ratioVal*sqrt((1-p0)/t0+(1-outcome[8])/outcome[1])
                ModelPairs[kk][14]=1/ratioVal
                ModelPairs[kk][15]=ModelPairs[kk][13]/ratioVal^2
            else
                missing+=1
            endif
            kk+=1
        endfor
    endfor
    TNBuild()
    scanType=3
    scanned=1
    TNProgress("Comparison complete    /    rows without a usable ratio   "+num2istr(missing))
End


// Electrode plateaus are separated by gaps. The step plot is the wall bias,
// whereas PhiZR is the solution inside the bore.
Function TNStackPlot()
    Wave LowZ,HighZ,BiasV,Faces
    Variable nn=numpnts(LowZ)
    Make/O/D/N=(3*nn) StackZ=NaN,StackBias=NaN
    Variable ii
    for(ii=0;ii<nn;ii+=1)
        StackZ[3*ii]=LowZ[ii]
        StackZ[3*ii+1]=HighZ[ii]
        StackBias[3*ii,3*ii+1]=BiasV[ii]
    endfor
    Make/O/D/N=5 DoorZ,MirrorZ,EndR
    DoorZ[0,1]=Faces[2]
    DoorZ[2,3]=Faces[3]
    DoorZ[4]=Faces[2]
    MirrorZ[0,1]=Faces[0]
    MirrorZ[2,3]=Faces[1]
    MirrorZ[4]=Faces[0]
    EndR={0,1,1,0,0}
    Duplicate/O EndR,DoorR
End

// One seed per length and case. Case 1 is drawn once per length.
Function TNCases()
    Wave Plan,BeamStats,Faces
    NVAR scanned,scanType,prepared,hasImage,hasField
    Variable lo=Plan[%ScanFirst],hi=Plan[%ScanLast],ne=TNCount(Plan),nEnds=5-Plan[%Family]
    Variable includeFive=Plan[%Family]==2 || Plan[%Dimensions]==2
    Variable nCases=5+(Plan[%Family]==3 && includeFive),nc=hi-lo+1
    Variable ii,jj,kk=0,refRow,ratioVal,actualP,idealP,priorRow,errVal,missing=0
    if(!hasImage || !hasField)
        Abort "Load the beam and field inputs before comparing the chapter cases."
    endif
    if(!TNInt(lo,1,ne) || !TNInt(hi,lo,ne-2*nEnds-Plan[%Door]+1))
        Abort "Check the length range and starting door for this trap."
    endif
    if(Plan[%Ends]!=nEnds)
        Abort "Use the standard end group size for the chapter cases."
    endif
    TNBuild()
    prepared=0
    Duplicate/FREE Plan,cfg
    TNApplyCase(cfg,4)
    TNValidate(cfg)
    TNBeam(cfg)
    TNBeginBatch()
    Make/O/D/N=8 CaseBeam=BeamStats[p]
    Make/FREE/D/N=10 outcome
    Make/O/D/N=(nc*nCases,31) CaseData=NaN
    TNLabels(CaseData,1,"Grounded;CaseID;DoorNo;Dimensions;Map;Beam;Theta_rad;SeedRun;Goal;Vertices;Trapped;Upstream;Downstream;Unknown;Complete;Fraction;SE;Delta1;DeltaSE;Factor;FactorSE;MirrorLow;MirrorHigh;DoorLow;DoorHigh;Omitted;SubtractCase;StepDelta;StepSE;HistoricalSE;FromCase;")
    for(ii=lo;ii<=hi;ii+=1)
        refRow=kk
        for(jj=1;jj<=6;jj+=1)
            if((jj==6 && Plan[%Family]==2) || (jj==5 && !includeFive))
                continue
            endif
            cfg=Plan[p]
            TNApplyCase(cfg,jj)
            cfg[%Central]=ii
            cfg[%Seed]=1+mod(Plan[%Seed]-1+6*(ii-lo)+jj-1,1000000000)
            if(Plan[%ThesisMode])
                cfg[%Goal]=50000000
            endif
            if(jj==1 && Plan[%IdealGoal]>0)
                cfg[%Goal]=Plan[%IdealGoal]
            endif
            TNValidate(cfg)
            TNProgress("Chapter 5    /    n = "+num2istr(ii)+"    /    case "+num2istr(jj))
            TNStack(cfg)
            TNPotential(cfg)
            TNSample(cfg,outcome,0)
            TNRecord(cfg,outcome,5,jj,kk+1,0)
            CaseData[kk][0]=ii
            CaseData[kk][1]=jj
            CaseData[kk][2]=cfg[%Door]
            CaseData[kk][3]=cfg[%Dimensions]
            CaseData[kk][4]=cfg[%Field]
            CaseData[kk][5]=cfg[%Beam]
            CaseData[kk][6]=TNTheta(cfg)
            CaseData[kk][7]=cfg[%Seed]
            CaseData[kk][8]=cfg[%Goal]
            CaseData[kk][9]=outcome[4]
            CaseData[kk][10,12]=outcome[q-9]
            CaseData[kk][13]=outcome[0]
            CaseData[kk][14,16]=outcome[q-7]
            CaseData[kk][21,24]=Faces[q-21]
            CaseData[kk][25]=cfg[%Beam] ? BeamStats[2] : 0
            actualP=outcome[8]
            idealP=CaseData[refRow][15]
            if(jj>1)
                priorRow=kk-1
                if(jj==6)
                    priorRow=refRow+3
                endif
                CaseData[kk][30]=jj
                CaseData[kk][26]=CaseData[priorRow][1]
                CaseData[kk][27]=actualP-CaseData[priorRow][15]
                if(jj==6)
                    // Figure 5.16 isolates the field contribution as Case 4 minus Case 6.
                    CaseData[kk][30]=4
                    CaseData[kk][26]=6
                    CaseData[kk][27]=CaseData[priorRow][15]-actualP
                endif
                CaseData[kk][28]=sqrt(outcome[9]^2+CaseData[priorRow][16]^2)
            endif
            if(numtype(actualP+idealP))
                missing+=1
            else
                CaseData[kk][17]=actualP-idealP
                CaseData[kk][18]=jj==1 ? 0 : sqrt(outcome[9]^2+CaseData[refRow][16]^2)
                if(actualP>0 && idealP>0)
                    ratioVal=idealP/actualP
                    errVal=ratioVal*sqrt((1-idealP)/CaseData[refRow][10]+(1-actualP)/outcome[1])
                    CaseData[kk][19]=ratioVal
                    CaseData[kk][20]=jj==1 ? 0 : errVal
                    CaseData[kk][29]=jj==1 ? 0 : ratioVal*sqrt(1/CaseData[refRow][10]+1/outcome[1]+1/CaseData[refRow][9]+1/outcome[4])
                else
                    missing+=1
                endif
            endif
            kk+=1
        endfor
    endfor
    TNBuild()
    scanType=4
    scanned=1
    TNProgress("Chapter 5    /    "+num2istr(kk)+" rows    /    "+num2istr(missing)+" unavailable factors")
End

// A historical planning number is deliberately kept separate from the simulated count.
Function TNPlanCount()
    Wave Plan
    String info
    if(Plan[%StopRule])
        sprintf info,"Target %.0f trapped. Stop at %.0f vertices.",Plan[%Goal],Plan[%Ceiling]
    else
        sprintf info,"Fixed request    %.0f decay vertices per model",Plan[%Goal]
    endif
    TitleBox planning,win=TNStudy,title=info
End

Function TNOutputFolder()
    NewPath/O/Q/M="Choose a private folder for BL2 results" TNOutput
    return V_flag
End

Function TNWriteResult()
    Wave Applied
    NVAR ran,scanned,scanType,caseNo,hasPath,picked
    SVAR lastFile
    String outName,fullName,summaryPath,kind="Sample",summaryName="RunData"
    String keepList="Applied;Faces;Electrode;LengthMM;GapMM;LowZ;HighZ;BiasV;BeamStats;PhiZR;FieldMag;FieldX;FieldY;FieldZ;LineX;LineY;LineZ;"
    Variable ii=1,needImage,needMap
    if(!TNCurrent() || (!ran && !scanned))
        Abort "Run a sample or scan with the current settings before saving."
    endif
    PathInfo TNOutput
    if(!V_flag)
        if(TNOutputFolder())
            return -1
        endif
    endif
    needImage=Applied[%Beam] || (scanned && scanType>=3)
    needMap=Applied[%Field] || (scanned && scanType>=3)
    if(needImage)
        keepList+="BgFit;BgMask;"
        if(Applied[%Background]>=3)
            keepList+="Regions;"
        endif
        keepList+="InputImage;RawImage;PlaneImage;CleanImage;RingR;RingMean;FullPDF;BeamR;BeamPDF;BeamCDF;imageOrigin;beamID;"
    endif
    if(needMap)
        keepList+="MapX;MapY;MapZ;ZNodes;"
    endif
    if(Applied[%Dimensions]==2)
        keepList+="UsedDims;"
    endif
    if(ran)
        Wave Totals
        Make/O/D/N=(1,10) RunData=Totals[q]
        TNLabels(RunData,1,"Unknown;Trapped;Upstream;Downstream;Vertices;PLow;PHigh;Complete;Fraction;StdError;")
        keepList+="RunData;Totals;"
        if(ran==1)
            keepList+="Events;BirthXY;RadiusCounts;EnergyCounts;"
            if(hasPath)
                keepList+="Trail;TrackXYZ;picked;"
            endif
        endif
    else
        kind=StringFromList(scanType,"Length;Position;Repeat;Comparison;Cases;")
        if(scanType==4)
            summaryName="CaseData"
            keepList+="CaseData;CaseBeam;"
        elseif(scanType==3)
            summaryName="ModelPairs"
            keepList+="ModelPairs;CompareBeam;"
        else
            summaryName="ScanData"
            keepList+="ScanData;"
        endif
    endif
    Make/O/D/N=(1,7) RunInfo
    TNLabels(RunInfo,1,"Version;Family;PanelCase;ScanType;Angle_mrad;Door_V;Mirror_V;")
    RunInfo[0][0]=132
    RunInfo[0][1]=Applied[%Family]
    RunInfo[0][2]=caseNo
    RunInfo[0][3]=scanned ? scanType : -1
    RunInfo[0][4]=TNTheta(Applied)*1000
    RunInfo[0][5]=Applied[%DoorV]
    RunInfo[0][6]=Applied[%MirrorV]
    keepList+="RunInfo;"
    PathInfo TNOutput
    String baseDir=S_path
    do
        sprintf outName,"BL2_M%d_%s_%.0f_%03d",Applied[%Family],kind,Applied[%Seed],ii
        ii+=1
        fullName=baseDir+outName+".pxp"
        summaryPath=baseDir+outName+".tsv"
        GetFileFolderInfo/Q/Z fullName
        if(V_flag)
            GetFileFolderInfo/Q/Z summaryPath
            if(V_flag)
                break
            endif
        endif
    while(ii<=100000)
    if(ii>100000)
        Abort "Choose another results folder."
    endif
    Wave summaryW=$summaryName
    // Keep the common run conditions alongside every exported row.
    Variable ncOut=DimSize(summaryW,1)
    Duplicate/O summaryW,ResultRows
    Redimension/N=(-1,ncOut+6) ResultRows
    SetDimLabel 1,ncOut,TrapFamily,ResultRows
    SetDimLabel 1,(ncOut+1),Door_V,ResultRows
    SetDimLabel 1,(ncOut+2),Mirror_V,ResultRows
    SetDimLabel 1,(ncOut+3),InitialSeed,ResultRows
    SetDimLabel 1,(ncOut+4),StopRule,ResultRows
    SetDimLabel 1,(ncOut+5),PanelTarget,ResultRows
    ResultRows[][ncOut]=Applied[%Family]
    ResultRows[][ncOut+1]=Applied[%DoorV]
    ResultRows[][ncOut+2]=Applied[%MirrorV]
    ResultRows[][ncOut+3]=Applied[%Seed]
    ResultRows[][ncOut+4]=Applied[%StopRule]
    ResultRows[][ncOut+5]=Applied[%Goal]
    NVAR batchStart
    TNRows(batchStart)
    keepList+="ResultRows;RunValues;RunLabels;"
    SaveData/Q/J=keepList fullName
    AbortOnRTE
    TNExportLog(summaryPath,0)
    AbortOnRTE
    lastFile=outName
    Print "Saved BL2 data and summary in ",baseDir,outName
    TNProgress("Saved    "+outName+".pxp    and    "+outName+".tsv")
    return 0
End

Function TNAutoSave()
    NVAR autoWrite
    TNFinishBatch()
    if(autoWrite)
        TNWriteResult()
    endif
    if(WinType("TNDetails"))
        TNHistoryView(2)
    endif
    if(WinType("TNHistory"))
        TNHistoryView(0)
    endif
End

Function TNCaseTraces(vw)
    Variable vw
    Wave CaseData
    Variable ii,jj,kk,nx=1+CaseData[DimSize(CaseData,0)-1][0]-CaseData[0][0]
    Variable colNo=15+2*(vw-28)
    Make/O/D/N=(nx) CaseX=CaseData[0][0]+p
    Make/O/D/N=6 CaseMask=0
    Make/O/D/N=(nx,6) SeriesY=NaN,SeriesSD=NaN
    for(ii=0;ii<DimSize(CaseData,0);ii+=1)
        jj=CaseData[ii][0]-CaseData[0][0]
        kk=CaseData[ii][1]-1
        CaseMask[kk]=1
        SeriesY[jj][kk]=CaseData[ii][colNo]
        SeriesSD[jj][kk]=CaseData[ii][colNo+1]
    endfor
    Make/O/D/N=(nx) CaseY1=SeriesY[p][0],CaseE1=SeriesSD[p][0]
    Make/O/D/N=(nx) CaseY2=SeriesY[p][1],CaseE2=SeriesSD[p][1]
    Make/O/D/N=(nx) CaseY3=SeriesY[p][2],CaseE3=SeriesSD[p][2]
    Make/O/D/N=(nx) CaseY4=SeriesY[p][3],CaseE4=SeriesSD[p][3]
    Make/O/D/N=(nx) CaseY5=SeriesY[p][4],CaseE5=SeriesSD[p][4]
    Make/O/D/N=(nx) CaseY6=SeriesY[p][5],CaseE6=SeriesSD[p][5]
End
Function/S TNPlotNames(vw)
    Variable vw
    switch(vw)
        case 0:
            return "AxisV;OuterV;"
        case 1:
            return "PhiZR;"
        case 2:
            return "FieldMag;"
        case 3:
            return "LineX;LineZ;LineY;"
        case 4:
            return "RawImage;"
        case 5:
            return "PlaneImage;"
        case 6:
            return "CleanImage;"
        case 7:
            return "RingMean;RingR;"
        case 8:
            return "RecoilView;"
        case 9:
            return "RadiusCounts;"
        case 10:
            return "BirthXY;"
        case 11:
            return "BornR;BornZ;"
        case 12:
            return "TrappedR;TrappedZ;"
        case 13:
            return "LostR;LostZ;"
        case 14:
            return "FlightZ;TimeUS;"
        case 15:
            return "TotalETrace;TimeUS;ParallelE;TransverseE;PotentialE;"
        case 16:
            return "ScanP;ScanX;FitLine;ScanSD;"
        case 17:
            return "Correction;ScanX;CorrSD;"
        case 18:
            return "Deviation;ScanX;ResidualSD;"
        case 19:
            return "FullPDF;RingR;BeamPDF;BeamR;"
        case 20:
            return "FieldX;FieldY;"
        case 21:
            return "EnergyCounts;"
        case 22:
            return "LongSpeed;PerpSpeed;FlightZ;"
        case 23:
            return "ParallelE;TransverseE;KineticE;PotentialE;TotalETrace;FlightZ;"
        case 24:
            return "TrappedR;TrappedZ;LostR;LostZ;UnknownR;UnknownZ;MirrorZ;DoorZ;EndR;DoorR;"
        case 25:
            return "BirthY;BirthX;"
        case 26:
            return "StackBias;StackZ;"
        case 27:
            return "ScanN;ScanX;ScanT;"
        case 28:
            return "CaseY1;CaseX;CaseMask;CaseE1;CaseY2;CaseE2;CaseY3;CaseE3;CaseY4;CaseE4;CaseY5;CaseE5;CaseY6;CaseE6;"
        case 29:
            return "CaseY1;CaseX;CaseMask;CaseE1;CaseY2;CaseE2;CaseY3;CaseE3;CaseY4;CaseE4;CaseY5;CaseE5;CaseY6;CaseE6;"
        case 30:
            return "CaseY1;CaseX;CaseMask;CaseE1;CaseY2;CaseE2;CaseY3;CaseE3;CaseY4;CaseE4;CaseY5;CaseE5;CaseY6;CaseE6;"
    endswitch
    return ""
End

Function TNDraw(vw,scanLabel,large)
    Variable vw,large
    String scanLabel
    Wave/Z AxisV,OuterV
    Wave/Z PhiZR
    Wave/Z FieldMag
    Wave/Z LineX,LineZ,LineY
    Wave/Z RawImage
    Wave/Z PlaneImage
    Wave/Z CleanImage
    Wave/Z RingMean,RingR
    Wave/Z RecoilView
    Wave/Z RadiusCounts
    Wave/Z BirthXY
    Wave/Z BornR,BornZ
    Wave/Z TrappedR,TrappedZ
    Wave/Z LostR,LostZ
    Wave/Z FlightZ,TimeUS
    Wave/Z TotalETrace,ParallelE,TransverseE,PotentialE
    Wave/Z ScanP,ScanX,FitLine,ScanSD
    Wave/Z Correction,CorrSD
    Wave/Z Deviation,ResidualSD
    Wave/Z FullPDF,BeamPDF,BeamR
    Wave/Z FieldX,FieldY
    Wave/Z UnknownR,UnknownZ,MirrorZ,DoorZ,EndR,DoorR,BirthX,BirthY,StackBias,StackZ,ScanN,ScanT
    Wave/Z CaseX,CaseMask,CaseY1,CaseY2,CaseY3,CaseY4,CaseY5,CaseY6
    Wave/Z CaseE1,CaseE2,CaseE3,CaseE4,CaseE5,CaseE6
    Wave/Z EnergyCounts,LongSpeed,PerpSpeed,KineticE
    switch(vw)
        case 0:
            AppendToGraph AxisV
            ModifyGraph rgb(AxisV)=(1800,24900,30700)
            ModifyGraph lsize(AxisV)=1.8,lstyle(AxisV)=0
            AppendToGraph OuterV
            ModifyGraph rgb(OuterV)=(53300,20400,5100)
            ModifyGraph lsize(OuterV)=1.8,lstyle(OuterV)=2
            Legend/C/N=KeyBox/F=0/E/A=MB "\\s(AxisV) On axis       \\s(OuterV) Off axis"
            Label bottom "Axial position z (mm)"
            Label left "Potential (V)"
            break
        case 1:
            AppendImage PhiZR
            ModifyImage PhiZR ctab={*,*,Terrain,0},interpolate=0
            ColorScale/C/N=ScaleBar/F=0/A=RC/E image=PhiZR,heightPct=70,width=10,"V"
            Label bottom "Axial position z (mm)"
            Label left "Radius r (mm)"
            break
        case 2:
            AppendToGraph FieldMag
            ModifyGraph rgb(FieldMag)=(1800,24900,30700)
            ModifyGraph lsize(FieldMag)=1.8,lstyle(FieldMag)=0
            Label bottom "Axial position z (mm)"
            Label left "Magnetic field magnitude (T)"
            break
        case 3:
            AppendToGraph LineX vs LineZ
            ModifyGraph rgb(LineX)=(1800,24900,30700)
            ModifyGraph lsize(LineX)=1.8,lstyle(LineX)=0
            AppendToGraph LineY vs LineZ
            ModifyGraph rgb(LineY)=(53300,20400,5100)
            ModifyGraph lsize(LineY)=1.8,lstyle(LineY)=2
            Legend/C/N=KeyBox/F=0/E/A=MB "\\s(LineX) x       \\s(LineY) y"
            Label bottom "Axial position z (mm)"
            Label left "Transverse position (mm)"
            break
        case 4:
            AppendImage RawImage
            ModifyImage RawImage ctab={*,*,BlueHot,0},interpolate=0
            ColorScale/C/N=ScaleBar/F=0/A=RC/E image=RawImage,heightPct=70,width=10,"a.u."
            Label bottom "Horizontal position x (mm)"
            Label left "Vertical position y (mm)"
            break
        case 5:
            AppendImage PlaneImage
            ModifyImage PlaneImage ctab={*,*,BlueHot,0},interpolate=0
            ColorScale/C/N=ScaleBar/F=0/A=RC/E image=PlaneImage,heightPct=70,width=10,"a.u."
            Label bottom "Horizontal position x (mm)"
            Label left "Vertical position y (mm)"
            break
        case 6:
            AppendImage CleanImage
            ModifyImage CleanImage ctab={*,*,BlueHot,0},interpolate=0
            ColorScale/C/N=ScaleBar/F=0/A=RC/E image=CleanImage,heightPct=70,width=10,"a.u."
            Label bottom "Horizontal position x (mm)"
            Label left "Vertical position y (mm)"
            break
        case 7:
            AppendToGraph RingMean vs RingR
            ModifyGraph rgb(RingMean)=(1800,24900,30700)
            ModifyGraph mode(RingMean)=4,marker(RingMean)=19,msize(RingMean)=1.8,lsize(RingMean)=1.5
            Label bottom "Radius r (mm)"
            Label left "Mean ring intensity (a.u.)"
            break
        case 8:
            AppendToGraph RecoilView
            ModifyGraph rgb(RecoilView)=(1800,24900,30700)
            ModifyGraph lsize(RecoilView)=1.8,lstyle(RecoilView)=0
            Label bottom "Proton kinetic energy (eV)"
            Label left "Probability density (1/eV)"
            break
        case 9:
            AppendToGraph RadiusCounts
            ModifyGraph rgb(RadiusCounts)=(1800,24900,30700)
            ModifyGraph mode(RadiusCounts)=6,lsize(RadiusCounts)=1.5
            Label bottom "Birth radius (mm)"
            Label left "Vertices per bin"
            break
        case 10:
            AppendImage BirthXY
            Variable topColor=max(1,WaveMax(BirthXY))
            ModifyImage BirthXY ctab={0.25,topColor,Red,1},log=1,interpolate=0
            ColorScale/C/N=ScaleBar/F=0/A=RC/E image=BirthXY,heightPct=70,width=10,"Events"
            Label bottom "Horizontal position x (mm)"
            Label left "Vertical position y (mm)"
            break
        case 11:
            AppendToGraph BornR vs BornZ
            ModifyGraph rgb(BornR)=(1800,24900,30700)
            ModifyGraph mode(BornR)=3,marker(BornR)=19,msize(BornR)=1.5
            Label bottom "Birth position z (mm)"
            Label left "Birth radius (mm)"
            break
        case 12:
            AppendToGraph TrappedR vs TrappedZ
            ModifyGraph rgb(TrappedR)=(1800,24900,30700)
            ModifyGraph mode(TrappedR)=3,marker(TrappedR)=19,msize(TrappedR)=1.5
            Label bottom "Birth position z (mm)"
            Label left "Birth radius (mm)"
            break
        case 13:
            AppendToGraph LostR vs LostZ
            ModifyGraph rgb(LostR)=(1800,24900,30700)
            ModifyGraph mode(LostR)=3,marker(LostR)=19,msize(LostR)=1.5
            Label bottom "Birth position z (mm)"
            Label left "Birth radius (mm)"
            break
        case 14:
            AppendToGraph FlightZ vs TimeUS
            ModifyGraph rgb(FlightZ)=(1800,24900,30700)
            ModifyGraph mode(FlightZ)=4,marker(FlightZ)=19,msize(FlightZ)=1.8,lsize(FlightZ)=1.5
            Label bottom "Elapsed time (µs)"
            Label left "Guiding center z (mm)"
            break
        case 15:
            AppendToGraph TotalETrace vs TimeUS
            ModifyGraph rgb(TotalETrace)=(1800,24900,30700)
            ModifyGraph lsize(TotalETrace)=1.8,lstyle(TotalETrace)=0
            AppendToGraph ParallelE vs TimeUS
            ModifyGraph rgb(ParallelE)=(53300,20400,5100)
            ModifyGraph lsize(ParallelE)=1.8,lstyle(ParallelE)=2
            AppendToGraph TransverseE vs TimeUS
            ModifyGraph rgb(TransverseE)=(25000,20000,46000)
            ModifyGraph lsize(TransverseE)=1.8,lstyle(TransverseE)=0
            AppendToGraph PotentialE vs TimeUS
            ModifyGraph rgb(PotentialE)=(3100,37000,26500)
            ModifyGraph lsize(PotentialE)=1.8,lstyle(PotentialE)=2
            Legend/C/N=KeyBox/F=0/E/A=MB "\\s(TotalETrace) Total       \\s(ParallelE) Parallel       \\s(TransverseE) Transverse       \\s(PotentialE) Electric"
            Label bottom "Elapsed time (µs)"
            Label left "Energy (eV)"
            if(numpnts(TimeUS)==1)
                ModifyGraph mode=3,marker=19,msize=3
            endif
            break
        case 16:
            AppendToGraph ScanP vs ScanX
            ModifyGraph rgb(ScanP)=(1800,24900,30700)
            ModifyGraph mode(ScanP)=3,marker(ScanP)=19,msize(ScanP)=3.5
            AppendToGraph FitLine vs ScanX
            ModifyGraph rgb(FitLine)=(53300,20400,5100)
            ModifyGraph lsize(FitLine)=1.8,lstyle(FitLine)=2
            ErrorBars ScanP Y,wave=(ScanSD,ScanSD)
            Legend/C/N=KeyBox/F=0/E/A=MB "\\s(ScanP) Sample       \\s(FitLine) Linear guide"
            Label bottom scanLabel
            Label left "Trapped fraction"
            break
        case 17:
            AppendToGraph Correction vs ScanX
            ModifyGraph rgb(Correction)=(1800,24900,30700)
            ModifyGraph mode(Correction)=3,marker(Correction)=19,msize(Correction)=3.5
            ErrorBars Correction Y,wave=(CorrSD,CorrSD)
            Label bottom "Grounded electrodes"
            Label left "Correction factor"
            break
        case 18:
            AppendToGraph Deviation vs ScanX
            ModifyGraph rgb(Deviation)=(1800,24900,30700)
            ModifyGraph mode(Deviation)=3,marker(Deviation)=19,msize(Deviation)=3.5
            ErrorBars Deviation Y,wave=(ResidualSD,ResidualSD)
            Label bottom scanLabel
            Label left "Residual in trapped fraction"
            break
        case 19:
            AppendToGraph FullPDF vs RingR
            ModifyGraph rgb(FullPDF)=(1800,24900,30700)
            ModifyGraph lsize(FullPDF)=1.8,lstyle(FullPDF)=2
            AppendToGraph BeamPDF vs BeamR
            ModifyGraph rgb(BeamPDF)=(53300,20400,5100)
            ModifyGraph lsize(BeamPDF)=1.8,lstyle(BeamPDF)=0
            Legend/C/N=KeyBox/F=0/E/A=MB "\\s(FullPDF) Full image       \\s(BeamPDF) Selected"
            Label bottom "Radius r (mm)"
            Label left "Radial probability density (1/mm)"
            break
        case 20:
            AppendToGraph FieldX
            ModifyGraph rgb(FieldX)=(1800,24900,30700)
            ModifyGraph lsize(FieldX)=1.8,lstyle(FieldX)=0
            AppendToGraph FieldY
            ModifyGraph rgb(FieldY)=(53300,20400,5100)
            ModifyGraph lsize(FieldY)=1.8,lstyle(FieldY)=2
            Legend/C/N=KeyBox/F=0/E/A=MB "\\s(FieldX) Bx       \\s(FieldY) By"
            Label bottom "Axial position z (mm)"
            Label left "On-axis field component (T)"
            break
        case 21:
            AppendToGraph EnergyCounts
            ModifyGraph rgb(EnergyCounts)=(1800,24900,30700)
            ModifyGraph mode(EnergyCounts)=6,lsize(EnergyCounts)=1.5
            Label bottom "Sampled kinetic energy (eV)"
            Label left "Vertices per 5 eV"
            break
        case 22:
            AppendToGraph LongSpeed vs FlightZ
            AppendToGraph PerpSpeed vs FlightZ
            ModifyGraph rgb(LongSpeed)=(1800,24900,30700),rgb(PerpSpeed)=(53300,20400,5100)
            ModifyGraph mode=3,marker(LongSpeed)=19,marker(PerpSpeed)=8,msize=2
            Legend/C/N=KeyBox/F=0/E/A=MB "\\s(LongSpeed) Axial velocity       \\s(PerpSpeed) Transverse speed"
            Label bottom "Guiding center z (mm)"
            Label left "Velocity (m/s)"
            break
        case 23:
            AppendToGraph ParallelE vs FlightZ
            AppendToGraph TransverseE vs FlightZ
            AppendToGraph KineticE vs FlightZ
            AppendToGraph PotentialE vs FlightZ
            AppendToGraph TotalETrace vs FlightZ
            ModifyGraph mode=3,marker=19,msize=1.8
            ModifyGraph rgb(ParallelE)=(53300,20400,5100),rgb(TransverseE)=(25000,20000,46000)
            ModifyGraph rgb(KineticE)=(12000,36000,50000),rgb(PotentialE)=(3100,37000,26500)
            ModifyGraph rgb(TotalETrace)=(9000,9000,9000)
            Legend/C/N=KeyBox/F=0/E/A=MB "\\s(ParallelE) Parallel    \\s(TransverseE) Transverse    \\s(KineticE) Kinetic    \\s(PotentialE) Electric    \\s(TotalETrace) Total"
            Label bottom "Guiding center z (mm)"
            Label left "Energy (eV)"
            break
        case 24:
            AppendToGraph TrappedR vs TrappedZ
            AppendToGraph LostR vs LostZ
            AppendToGraph UnknownR vs UnknownZ
            AppendToGraph EndR vs MirrorZ
            AppendToGraph DoorR vs DoorZ
            ModifyGraph mode(TrappedR)=3,marker(TrappedR)=19,msize(TrappedR)=1.7,rgb(TrappedR)=(1200,25000,33000)
            ModifyGraph mode(LostR)=3,marker(LostR)=8,msize(LostR)=2,rgb(LostR)=(52000,17700,3900)
            ModifyGraph mode(UnknownR)=3,marker(UnknownR)=1,msize(UnknownR)=3,rgb(UnknownR)=(31000,5100,42000)
            ModifyGraph lstyle(EndR)=2,lsize(EndR)=1.5,rgb(EndR)=(22000,26000,29000)
            ModifyGraph lstyle(DoorR)=2,lsize(DoorR)=1.5,rgb(DoorR)=(22000,26000,29000)
            Legend/C/N=KeyBox/F=0/E/A=MB "\\s(TrappedR) Trapped   \\s(LostR) Escaped   \\s(UnknownR) Unresolved   \\s(EndR) Mirror and door"
            SetAxis bottom 0,400
            Label bottom "Birth position z (mm)"
            Label left "Birth radius (mm)"
            break
        case 25:
            AppendToGraph BirthY vs BirthX
            ModifyGraph mode=3,marker=19,msize=1.5,rgb=(1500,24500,30000)
            Variable spanXY=max(1,ceil(max(max(abs(WaveMin(BirthX)),WaveMax(BirthX)),max(abs(WaveMin(BirthY)),WaveMax(BirthY)))))
            SetAxis bottom (-spanXY),spanXY
            SetAxis left (-spanXY),spanXY
            Label bottom "Birth position x (mm)"
            Label left "Birth position y (mm)"
            break
        case 26:
            AppendToGraph StackBias vs StackZ
            ModifyGraph mode=4,marker=19,msize=2.8,lsize=2,rgb=(1400,25200,30000)
            SetAxis bottom 0,400
            Label bottom "Axial position z (mm)"
            Label left "Electrode potential (V)"
            break
        case 27:
            AppendToGraph ScanN vs ScanX
            AppendToGraph ScanT vs ScanX
            ModifyGraph mode=4,msize=4,lsize=1.4,marker(ScanN)=19,marker(ScanT)=8,lstyle(ScanT)=2
            ModifyGraph rgb(ScanN)=(1600,24900,30000),rgb(ScanT)=(51000,18200,4200)
            Legend/C/N=KeyBox/F=0/E/A=MB "\\s(ScanN) Decay vertices    \\s(ScanT) Trapped protons"
            Label bottom scanLabel
            Label left "Count"
            break
        case 28:
            AppendToGraph CaseY1 vs CaseX
            ModifyGraph mode(CaseY1)=4,marker(CaseY1)=19,msize(CaseY1)=3.6,lsize(CaseY1)=1.3,rgb(CaseY1)=(7500,11600,16500)
            ErrorBars CaseY1 Y,wave=(CaseE1,CaseE1)
            AppendToGraph CaseY2 vs CaseX
            ModifyGraph mode(CaseY2)=4,marker(CaseY2)=8,msize(CaseY2)=3.6,lsize(CaseY2)=1.3,rgb(CaseY2)=(0,30500,28500)
            ErrorBars CaseY2 Y,wave=(CaseE2,CaseE2)
            AppendToGraph CaseY3 vs CaseX
            ModifyGraph mode(CaseY3)=4,marker(CaseY3)=17,msize(CaseY3)=3.6,lsize(CaseY3)=1.3,rgb(CaseY3)=(52000,18500,3100)
            ErrorBars CaseY3 Y,wave=(CaseE3,CaseE3)
            AppendToGraph CaseY4 vs CaseX
            ModifyGraph mode(CaseY4)=4,marker(CaseY4)=5,msize(CaseY4)=3.6,lsize(CaseY4)=1.3,rgb(CaseY4)=(23400,12100,41900)
            ErrorBars CaseY4 Y,wave=(CaseE4,CaseE4)
            if(CaseMask[4])
                AppendToGraph CaseY5 vs CaseX
                ModifyGraph mode(CaseY5)=4,marker(CaseY5)=16,msize(CaseY5)=3.6,lsize(CaseY5)=1.3,rgb(CaseY5)=(42000,8400,16200)
                ErrorBars CaseY5 Y,wave=(CaseE5,CaseE5)
            endif
            if(CaseMask[5])
                AppendToGraph CaseY6 vs CaseX
                ModifyGraph mode(CaseY6)=4,marker(CaseY6)=2,msize(CaseY6)=3.6,lsize(CaseY6)=1.3,rgb(CaseY6)=(3000,26000,51000)
                ErrorBars CaseY6 Y,wave=(CaseE6,CaseE6)
            endif
            if(!CaseMask[4])
                Legend/C/N=KeyBox/F=0/E/A=MB "\\s(CaseY1) 1   \\s(CaseY2) 2   \\s(CaseY3) 3   \\s(CaseY4) 4   \\s(CaseY6) 6"
            elseif(!CaseMask[5])
                Legend/C/N=KeyBox/F=0/E/A=MB "\\s(CaseY1) 1   \\s(CaseY2) 2   \\s(CaseY3) 3   \\s(CaseY4) 4   \\s(CaseY5) 5"
            else
                Legend/C/N=KeyBox/F=0/E/A=MB "\\s(CaseY1) 1   \\s(CaseY2) 2   \\s(CaseY3) 3   \\s(CaseY4) 4   \\s(CaseY5) 5   \\s(CaseY6) 6"
            endif
            Label bottom "Grounded electrodes"
            Label left "Trapped fraction"
            break
        case 29:
            AppendToGraph CaseY1 vs CaseX
            ModifyGraph mode(CaseY1)=4,marker(CaseY1)=19,msize(CaseY1)=3.6,lsize(CaseY1)=1.3,rgb(CaseY1)=(7500,11600,16500)
            ErrorBars CaseY1 Y,wave=(CaseE1,CaseE1)
            AppendToGraph CaseY2 vs CaseX
            ModifyGraph mode(CaseY2)=4,marker(CaseY2)=8,msize(CaseY2)=3.6,lsize(CaseY2)=1.3,rgb(CaseY2)=(0,30500,28500)
            ErrorBars CaseY2 Y,wave=(CaseE2,CaseE2)
            AppendToGraph CaseY3 vs CaseX
            ModifyGraph mode(CaseY3)=4,marker(CaseY3)=17,msize(CaseY3)=3.6,lsize(CaseY3)=1.3,rgb(CaseY3)=(52000,18500,3100)
            ErrorBars CaseY3 Y,wave=(CaseE3,CaseE3)
            AppendToGraph CaseY4 vs CaseX
            ModifyGraph mode(CaseY4)=4,marker(CaseY4)=5,msize(CaseY4)=3.6,lsize(CaseY4)=1.3,rgb(CaseY4)=(23400,12100,41900)
            ErrorBars CaseY4 Y,wave=(CaseE4,CaseE4)
            if(CaseMask[4])
                AppendToGraph CaseY5 vs CaseX
                ModifyGraph mode(CaseY5)=4,marker(CaseY5)=16,msize(CaseY5)=3.6,lsize(CaseY5)=1.3,rgb(CaseY5)=(42000,8400,16200)
                ErrorBars CaseY5 Y,wave=(CaseE5,CaseE5)
            endif
            if(CaseMask[5])
                AppendToGraph CaseY6 vs CaseX
                ModifyGraph mode(CaseY6)=4,marker(CaseY6)=2,msize(CaseY6)=3.6,lsize(CaseY6)=1.3,rgb(CaseY6)=(3000,26000,51000)
                ErrorBars CaseY6 Y,wave=(CaseE6,CaseE6)
            endif
            if(!CaseMask[4])
                Legend/C/N=KeyBox/F=0/E/A=MB "\\s(CaseY1) 1   \\s(CaseY2) 2   \\s(CaseY3) 3   \\s(CaseY4) 4   \\s(CaseY6) 6"
            elseif(!CaseMask[5])
                Legend/C/N=KeyBox/F=0/E/A=MB "\\s(CaseY1) 1   \\s(CaseY2) 2   \\s(CaseY3) 3   \\s(CaseY4) 4   \\s(CaseY5) 5"
            else
                Legend/C/N=KeyBox/F=0/E/A=MB "\\s(CaseY1) 1   \\s(CaseY2) 2   \\s(CaseY3) 3   \\s(CaseY4) 4   \\s(CaseY5) 5   \\s(CaseY6) 6"
            endif
            Label bottom "Grounded electrodes"
            Label left "Fraction minus Case 1"
            break
        case 30:
            AppendToGraph CaseY1 vs CaseX
            ModifyGraph mode(CaseY1)=4,marker(CaseY1)=19,msize(CaseY1)=3.6,lsize(CaseY1)=1.3,rgb(CaseY1)=(7500,11600,16500)
            ErrorBars CaseY1 Y,wave=(CaseE1,CaseE1)
            AppendToGraph CaseY2 vs CaseX
            ModifyGraph mode(CaseY2)=4,marker(CaseY2)=8,msize(CaseY2)=3.6,lsize(CaseY2)=1.3,rgb(CaseY2)=(0,30500,28500)
            ErrorBars CaseY2 Y,wave=(CaseE2,CaseE2)
            AppendToGraph CaseY3 vs CaseX
            ModifyGraph mode(CaseY3)=4,marker(CaseY3)=17,msize(CaseY3)=3.6,lsize(CaseY3)=1.3,rgb(CaseY3)=(52000,18500,3100)
            ErrorBars CaseY3 Y,wave=(CaseE3,CaseE3)
            AppendToGraph CaseY4 vs CaseX
            ModifyGraph mode(CaseY4)=4,marker(CaseY4)=5,msize(CaseY4)=3.6,lsize(CaseY4)=1.3,rgb(CaseY4)=(23400,12100,41900)
            ErrorBars CaseY4 Y,wave=(CaseE4,CaseE4)
            if(CaseMask[4])
                AppendToGraph CaseY5 vs CaseX
                ModifyGraph mode(CaseY5)=4,marker(CaseY5)=16,msize(CaseY5)=3.6,lsize(CaseY5)=1.3,rgb(CaseY5)=(42000,8400,16200)
                ErrorBars CaseY5 Y,wave=(CaseE5,CaseE5)
            endif
            if(CaseMask[5])
                AppendToGraph CaseY6 vs CaseX
                ModifyGraph mode(CaseY6)=4,marker(CaseY6)=2,msize(CaseY6)=3.6,lsize(CaseY6)=1.3,rgb(CaseY6)=(3000,26000,51000)
                ErrorBars CaseY6 Y,wave=(CaseE6,CaseE6)
            endif
            if(!CaseMask[4])
                Legend/C/N=KeyBox/F=0/E/A=MB "\\s(CaseY1) 1   \\s(CaseY2) 2   \\s(CaseY3) 3   \\s(CaseY4) 4   \\s(CaseY6) 6"
            elseif(!CaseMask[5])
                Legend/C/N=KeyBox/F=0/E/A=MB "\\s(CaseY1) 1   \\s(CaseY2) 2   \\s(CaseY3) 3   \\s(CaseY4) 4   \\s(CaseY5) 5"
            else
                Legend/C/N=KeyBox/F=0/E/A=MB "\\s(CaseY1) 1   \\s(CaseY2) 2   \\s(CaseY3) 3   \\s(CaseY4) 4   \\s(CaseY5) 5   \\s(CaseY6) 6"
            endif
            Label bottom "Grounded electrodes"
            Label left "Correction factor"
            break
    endswitch
    // Match physical x and y distances. A rectangular detector may have unequal pixel counts.
    if((vw>=4 && vw<=6) || vw==10 || vw==25)
        if(vw>=4 && vw<=6)
            Wave imgXY=$StringFromList(0,TNPlotNames(vw))
            Variable wX=DimSize(imgXY,0),wY=DimSize(imgXY,1)
            Variable dx0=DimDelta(imgXY,0),radXY=0.5*max(wX,wY)*dx0
            Variable midX=DimOffset(imgXY,0)+0.5*(wX-1)*dx0
            Variable midY=DimOffset(imgXY,1)+0.5*(wY-1)*dx0
            SetAxis bottom (midX-radXY),(midX+radXY)
            SetAxis left (midY-radXY),(midY+radXY)
        endif
        ModifyGraph width={Plan,1,bottom,left}
    endif
    ModifyGraph mirror=1,minor=1,tick=2,standoff=0,axThick=1,fSize=11
    if(large)
        ModifyGraph fSize=14,axThick=1.3
    endif
End

Function TNPlot(vw,large)
    Variable vw,large
    Wave Plan,BeamStats,Totals
    NVAR ran,scanned,hasPath,scanType,picked,viewID
    SVAR whichFigure
    String heading=StringFromList(vw,TNViews),detail="",scanLabel="Grounded electrodes"
    String names,itemName,win,basePath=GetDataFolder(1)
    String family=SelectString(Plan[%Family]==3,"Mark II","Mark III")
    Variable ii
    if(!TNCurrent())
        Abort "Settings changed. Build the model or run the simulation first."
    endif
    if(((vw>=4 && vw<=7) || vw==19) && !Plan[%Beam])
        Abort "Select the image source and build the model first."
    endif
    if(((vw>=9 && vw<=15) || vw==21 || vw==22 || vw==23 || vw==24 || vw==25) && ran!=1)
        Abort "Run a sample with Keep all events selected."
    endif
    if((vw>=16 && vw<=18) || vw==27)
        if(!scanned || scanType>=3 || (vw==17 && scanType!=0))
            Abort "Run the corresponding scan first. Factors require a length scan."
        endif
        Wave ScanX,FitLine
        if(vw==18 && (numpnts(ScanX)<2 || numtype(FitLine[0])))
            Abort "Residuals require a complete scan with at least two points."
        endif
        scanLabel=StringFromList(scanType,"Grounded electrodes;First grounded electrode;Repeat number;")
        detail=family+"    /    "+StringFromList(scanType,"Length scan;Position scan;Repeat runs;")+"    /    bars show one statistical standard error"
        if(vw==27)
            detail=family+"    /    counts per scan point"
        endif
    elseif(vw>=28)
        if(!scanned || scanType!=4)
            Abort "Run Chapter 5 cases from Study first."
        endif
        TNCaseTraces(vw)
        detail=family+"    /    case numbers in legend    /    bars show one statistical standard error"
    elseif(vw==14 || vw==15 || vw==22 || vw==23)
        if(!large || !hasPath)
            TNReplay()
        endif
        Wave Events
        detail="Event "+num2istr(picked)+"    /    "+StringFromList(Events[picked-1][16],"unresolved;trapped;escaped upstream;escaped downstream;")
        if(!Events[picked-1][17])
            detail+="    /    classified at birth"
        endif
    elseif(vw==0 || vw==1 || vw==26)
        sprintf detail,"%s    /    door %.5g V    /    mirror %.5g V    /    door #%d    /    n = %d",family,Plan[%DoorV],Plan[%MirrorV],Plan[%Door],Plan[%Central]
        if(vw==0)
            detail+="    /    second trace at "+num2str(Plan[%PlotRadius])+" mm"
        endif
    elseif(vw==2 || vw==3 || vw==20)
        detail=SelectString(Plan[%Field],"Uniform field","Calculated field")
        if(vw==3)
            detail+="    /    launches at z = 0 mm    /    azimuth "+num2str(Plan[%ViewAngle])+" degrees"
        endif
    elseif(vw==8)
        detail="Neutron beta decay    /    normalized Nachtmann spectrum"
    elseif(vw==19 || (vw>=4 && vw<=7))
        sprintf detail,"Pitch %.4g mm    /    center (%.2f, %.2f) px    /    omitted probability %.4g%%",Plan[%Pixel],BeamStats[0],BeamStats[1],100*BeamStats[2]
    else
        detail=family+"    /    "+num2istr(Totals[4])+" vertices    /    "+num2istr(Totals[0])+" unresolved"
        if(vw==11 || vw==12 || vw==13 || vw==24 || vw==25)
            detail+="    /    up to 50,000 points"
        endif
    endif
    if(vw==5 || vw==6)
        detail=StringFromList(Plan[%Background],"Border plane;Fixed level;No subtraction;Region plane;Region mean;")+"    /    "+detail
    endif
    if(large && ((vw>=4 && vw<=7) || vw==19))
        SVAR beamID
        detail=beamID+"    /    "+detail
    endif
    if(large)
        heading+="    (demo)"
        names=TNPlotNames(vw)+"Applied;Faces;BeamStats;"
        NewDataFolder/O/S root:Packages:BL2Demo13:Figures
        ii=1
        do
            win="TrapFig"+num2istr(ii)
            ii+=1
        while(WinType(win) || DataFolderExists(win))
        NewDataFolder/S $win
        for(ii=0;ii<ItemsInList(names);ii+=1)
            itemName=StringFromList(ii,names)
            Wave originW=$(basePath+itemName)
            Duplicate/O originW,$itemName
        endfor
        if((vw>=4 && vw<=6) || vw==10 || vw==25)
            Display/K=1/N=$win/W=(50,55,734,643) as heading
        else
            Display/K=1/N=$win/W=(50,55,770,525) as heading
        endif
        TNDraw(vw,scanLabel,1)
        TextBox/C/N=Caption/F=0/E/A=MT "\\Z16"+heading+"\r\\Z11"+detail
        whichFigure=win
        SetDataFolder $basePath
    else
        viewID=vw
        DoWindow/F TNPanel
        TitleBox chartName,win=TNPanel,title=heading
        TitleBox chartDetail,win=TNPanel,title=detail
        KillWindow/Z TNPanel#Plot
        if((vw>=4 && vw<=6) || vw==10 || vw==25)
            Display/HOST=TNPanel/N=Plot/W=(478,166,879,478)
        else
            Display/HOST=TNPanel/N=Plot/W=(333,166,1024,478)
        endif
        SetActiveSubwindow TNPanel#Plot
        TNDraw(vw,scanLabel,0)
        SetActiveSubwindow TNPanel
    endif
End

Function TNPublish()
    String win=WinName(0,1),noteStr="",fileStr
    Variable kind=1
    if(!StringMatch(win,"TrapFig*"))
        Abort "Open an independent figure and bring it to the front first."
    endif
    Prompt kind,"Format",popup,"PDF;PNG at 600 dpi;SVG;"
    Prompt noteStr,"Optional figure note"
    DoPrompt "Save "+win,kind,noteStr
    if(V_flag)
        return -1
    endif
    if(strlen(noteStr))
        TextBox/W=$win/N=RunNote/F=0/A=LT noteStr
    endif
    fileStr=win+StringFromList(kind-1,".pdf;.png;.svg;")
    if(kind==1)
        SavePICT/WIN=$win/E=-8/EF=2/Z as fileStr
    elseif(kind==2)
        SavePICT/WIN=$win/E=-5/RES=600/Z as fileStr
    else
        SavePICT/WIN=$win/E=-9/Z as fileStr
    endif
    if(V_flag)
        Print "No figure was written."
    endif
End

Function TNGizmo(cmd)
    String cmd
    NVAR ran
    Wave Plan
    if(cmpstr(cmd,"beam3D")==0 && !Plan[%Beam])
        Abort "Select an image beam and build the model."
    endif
    if(!TNCurrent() || (ran!=1 && (cmpstr(cmd,"orbit")==0 || cmpstr(cmd,"cloud")==0)))
        Abort "Build the potential or run a sample first."
    endif
    if(cmpstr(cmd,"orbit")==0)
        TNReplay()
        Wave Trail
        if(DimSize(Trail,0)<2)
            Abort "This event has no resolved path beyond its birth point."
        endif
    endif
    KillWindow/Z TNScene
    String sceneTitle=SelectString(Plan[%Family]==3,"Mark II","Mark III")
    NVAR picked
    if(cmpstr(cmd,"surface")==0)
        sceneTitle+="  |  Electrostatic potential  |  Door "+num2str(Plan[%DoorV])+" V, mirror "+num2str(Plan[%MirrorV])+" V"
    elseif(cmpstr(cmd,"beam3D")==0)
        sceneTitle+="  |  Beam intensity  |  "+StringFromList(Plan[%Background],"Border plane;Fixed level;No subtraction;Region plane;Region mean;")
    elseif(cmpstr(cmd,"lines3D")==0)
        sceneTitle+="  |  Magnetic field lines  |  "+SelectString(Plan[%Field],"Uniform field","Field map")
    elseif(cmpstr(cmd,"orbit")==0)
        sceneTitle+="  |  Guiding center  |  Event "+num2istr(picked)
    else
        Wave Cloud
        sceneTitle+="  |  Decay vertices  |  First "+num2istr(DimSize(Cloud,0))+" shown"
    endif
    NewGizmo/K=1/N=TNScene/W=(70,55,800,623)
    DoWindow/T TNScene,sceneTitle
    TNDrawScene(cmd)
End

// The panel and the checks draw from their own data folders.
Function TNDrawScene(cmd)
    String cmd
    Variable halfSpan=0,minZ=0,maxZ=400,cx0=0,cy0=0
    if(cmpstr(cmd,"surface")==0)
        Wave PhiZR
        AppendToGizmo/D surface=PhiZR,name=wellSurface
        ModifyGizmo ModifyObject=wellSurface,objectType=surface,property={surfaceColorType,2}
        ModifyGizmo ModifyObject=wellSurface,objectType=surface,property={surfaceCTab,Terrain}
    elseif(cmpstr(cmd,"beam3D")==0)
        Wave CleanImage
        AppendToGizmo/D surface=CleanImage,name=beamSurface
        ModifyGizmo ModifyObject=beamSurface,objectType=surface,property={surfaceColorType,2}
        ModifyGizmo ModifyObject=beamSurface,objectType=surface,property={surfaceCTab,BlueHot}
        halfSpan=0.5*max(DimSize(CleanImage,0),DimSize(CleanImage,1))*DimDelta(CleanImage,0)
        cx0=DimOffset(CleanImage,0)+0.5*(DimSize(CleanImage,0)-1)*DimDelta(CleanImage,0)
        cy0=DimOffset(CleanImage,1)+0.5*(DimSize(CleanImage,1)-1)*DimDelta(CleanImage,1)
        minZ=WaveMin(CleanImage)
        maxZ=max(minZ+1,WaveMax(CleanImage))
    elseif(cmpstr(cmd,"lines3D")==0)
        halfSpan=8
        Wave LineX,LineY,LineZ
        Make/O/D/N=(numpnts(LineZ),3) FieldPaths
        FieldPaths[][0]=LineX[p]
        FieldPaths[][1]=LineY[p]
        FieldPaths[][2]=LineZ[p]
        AppendToGizmo/D path=FieldPaths,name=fieldPath
        ModifyGizmo modifyObject=fieldPath,objectType=path,property={pathColorType,1}
        ModifyGizmo modifyObject=fieldPath,objectType=path,property={pathColor,0.02,0.39,0.49,1}
    elseif(cmpstr(cmd,"orbit")==0)
        Wave TrackXYZ
        Variable ii
        for(ii=0;ii<DimSize(TrackXYZ,0);ii+=1)
            halfSpan=max(halfSpan,max(abs(TrackXYZ[ii][0]),abs(TrackXYZ[ii][1])))
        endfor
        halfSpan=max(0.1,1.08*halfSpan)
        AppendToGizmo/D path=TrackXYZ,name=path0
        ModifyGizmo modifyObject=path0,objectType=path,property={pathColorType,1}
        ModifyGizmo modifyObject=path0,objectType=path,property={pathColor,0.02,0.39,0.49,1}
    else
        Wave Cloud
        Wave BornR
        halfSpan=max(1,ceil(WaveMax(BornR)))
        AppendToGizmo/D scatter=Cloud,name=scatter0
        ModifyGizmo modifyObject=scatter0,objectType=scatter,property={scatterColorType,0}
        ModifyGizmo modifyObject=scatter0,objectType=scatter,property={color,0.03,0.45,0.49,1}
        ModifyGizmo modifyObject=scatter0,objectType=scatter,property={size,0.1}
    endif
    AppendToGizmo/D axes=BoxAxes,name=axes0
    ModifyGizmo ModifyObject=axes0,objectType=Axes,property={0,ticks,3}
    ModifyGizmo ModifyObject=axes0,objectType=Axes,property={1,ticks,3}
    ModifyGizmo ModifyObject=axes0,objectType=Axes,property={2,ticks,3}
    ModifyGizmo ModifyObject=axes0,objectType=Axes,property={0,axisLabel,1}
    ModifyGizmo ModifyObject=axes0,objectType=Axes,property={1,axisLabel,1}
    ModifyGizmo ModifyObject=axes0,objectType=Axes,property={2,axisLabel,1}
    if(cmpstr(cmd,"surface")==0)
        ModifyGizmo ModifyObject=axes0,objectType=Axes,property={0,axisLabelText,"Axial position z (mm)"}
        ModifyGizmo ModifyObject=axes0,objectType=Axes,property={1,axisLabelText,"Radius r (mm)"}
        ModifyGizmo ModifyObject=axes0,objectType=Axes,property={2,axisLabelText,"Potential (V)"}
    else
        ModifyGizmo ModifyObject=axes0,objectType=Axes,property={0,axisLabelText,"x (mm)"}
        ModifyGizmo ModifyObject=axes0,objectType=Axes,property={1,axisLabelText,"y (mm)"}
        if(cmpstr(cmd,"beam3D")==0)
            ModifyGizmo ModifyObject=axes0,objectType=Axes,property={2,axisLabelText,"Intensity (a.u.)"}
        else
            ModifyGizmo ModifyObject=axes0,objectType=Axes,property={2,axisLabelText,"Axial position z (mm)"}
        endif
    endif
    if(halfSpan>0)
        Variable lowX=cx0-halfSpan,highX=cx0+halfSpan,lowY=cy0-halfSpan,highY=cy0+halfSpan
        ModifyGizmo setOuterBox={lowX,highX,lowY,highY,minZ,maxZ}
        ModifyGizmo scalingOption=48
    endif
    ModifyGizmo setQuaternion={0.206113,0.518613,0.772600,0.302713}
End

Function TNButton(ctrl,txt,px,py,ww)
    String ctrl,txt
    Variable px,py,ww
    Button $ctrl,pos={px,py},size={ww,25},title=txt,proc=TNClick,fSize=12
End

Function TNPanelMake()
    Wave Plan
    NVAR caseNo,viewID,picked,scaleUI
    KillWindow/Z TNPanel
    NewPanel/K=1/N=TNPanel/W=(25,45,1065,691) as "BL2   |   Proton trap nonlinearity   |   Synthetic demo"
    ModifyPanel fixedSize=1,expand=scaleUI,cbRGB=(62000,63400,64200)
    SetDrawEnv fillfgc=(3900,9400,15000),linethick=0
    DrawRect 0,0,1040,52
    SetDrawEnv fillfgc=(3200,39800,36900),linethick=0
    DrawRect 0,0,7,52
    TitleBox brand,pos={19,10},frame=0,title="BL2",fStyle=1,fSize=22,fColor=(65535,65535,65535)
    TitleBox project,pos={85,15},frame=0,title="Proton trap nonlinearity",fStyle=0,fSize=16,fColor=(55000,61500,63900)
    TitleBox identity,pos={326,18},frame=0,title="",fStyle=1,fSize=12,fColor=(65535,65535,65535)
    TNButton("load","Load inputs",644,14,99)
    TNButton("options","Settings",750,14,86)
    TNButton("zoomUI","Size",843,14,63)
    TNButton("checks","Run checks",913,14,111)
    GroupBox modelBox,pos={15,63},size={301,252},title="01   Trap and source",fSize=12,fStyle=1
    TNButton("second","Mark II",26,85,131)
    TNButton("third","Mark III",164,85,140)
    PopupMenu models,pos={26,118},size={132,23},bodyWidth=132,title="",mode=(caseNo+1),value="Custom model;Case 1;Case 2;Case 3;Case 4;Case 5;Case 6;",proc=TNChoice,fSize=12
    TNButton("study","Study...",165,117,139)
    SetVariable edCentral,pos={27,152},size={132,21},title="Grounded",value=Plan[%Central],limits={1,14,1},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edDoor,pos={168,152},size={135,21},title="Door #",value=Plan[%Door],limits={1,16,1},format="%.9g",fSize=12,proc=TNChanged
    PopupMenu Field,pos={26,182},size={132,23},bodyWidth=132,title="",mode=(Plan[%Field]+1),value="Uniform B;Field map;",proc=TNChoice,fSize=12
    PopupMenu Beam,pos={166,182},size={137,23},bodyWidth=137,title="",mode=(Plan[%Beam]+1),value="Line beam;Image beam;",proc=TNChoice,fSize=12
    SetVariable edTesla,pos={27,215},size={131,21},title="B (T)",value=Plan[%Tesla],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edVoltage,pos={168,215},size={135,21},title="Door V",value=Plan[%DoorV],limits={0,5000,0},format="%.9g",fSize=12,proc=TNChanged
    PopupMenu Diverge,pos={26,245},size={132,23},bodyWidth=132,title="",mode=(Plan[%Diverge]+1),value="Parallel;Diverging;",proc=TNChoice,fSize=12
    SetVariable edAngle,pos={168,245},size={135,21},title="mrad",value=Plan[%Angle],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable svMirror,pos={168,279},size={135,21},title="Mirror V",value=Plan[%MirrorV],limits={0,5000,0},format="%.9g",fSize=12,proc=TNChanged
    TitleBox angleRead,pos={27,281},frame=0,title="",fStyle=1,fSize=11,fColor=(3000,24000,26000)
    GroupBox runBox,pos={15,328},size={301,143},title="02   Monte Carlo",fSize=12,fStyle=1
    PopupMenu StopRule,pos={26,352},size={135,23},bodyWidth=135,title="",mode=(Plan[%StopRule]+1),value="Fixed vertices;Fixed trapped;",proc=TNChoice,fSize=12
    SetVariable edGoal,pos={168,352},size={135,21},title="Target",value=Plan[%Goal],limits={1,10000000000,1},format="%.11g",fSize=12,proc=TNChanged
    PopupMenu SeedMode,pos={26,386},size={92,23},bodyWidth=92,title="",mode=(Plan[%SeedMode]+1),value="Fixed seed;Random;",proc=TNChoice,fSize=11
    SetVariable edSeed,pos={121,387},size={86,21},title=" ",value=Plan[%Seed],limits={1,1000000000,1},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edPeriods,pos={211,387},size={94,21},title="Periods",value=Plan[%Periods],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    TNButton("build","Build model",26,424,131)
    TNButton("sample","Run sample",165,424,139)
    Button sample,fColor=(5200,30600,31100),valueColor=(1600,12500,16000),fStyle=1
    GroupBox scanBox,pos={15,485},size={301,117},title="03   Nonlinearity",fSize=12,fStyle=1
    SetVariable edScanFirst,pos={26,511},size={132,21},title="First n",value=Plan[%ScanFirst],limits={1,16,1},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edScanLast,pos={168,511},size={135,21},title="Last n",value=Plan[%ScanLast],limits={1,1000,1},format="%.9g",fSize=12,proc=TNChanged
    TNButton("lengths","Length",26,550,86)
    TNButton("positions","Position",118,550,90)
    TNButton("repeatRuns","Repeat",214,550,90)
    PopupMenu views,pos={333,68},size={185,23},bodyWidth=185,title="",mode=(viewID+1),value="Axial potential;Potential map;Field magnitude;Field line;Raw beam image;Beam background;Corrected beam;Radial profile;Recoil spectrum;Birth radius;Birth plane;Axial births;Trapped births;Escaped births;Guiding-center path;Energy balance;Trapping fraction;Correction factor;Scan residual;Beam probability;Field components;Recoil sample;Velocity vs z;Energy vs z;Birth outcomes;Birth positions in x and y;Electrode bias;Vertex counts;Case fractions;Case differences;Case factors;",proc=TNChoice,fSize=12
    TNButton("figure","Open graph",526,67,110)
    TNButton("surface","3D well",643,67,83)
    TNButton("cloud","3D births",733,67,92)
    TNButton("orbit","3D path",832,67,85)
    TNButton("tables","Tables...",924,67,100)
    TNButton("nicoTable","Nico 2005 table",659,102,128)
    TNButton("stack","Electrodes",794,102,99)
    TNButton("details","Full run log",900,102,124)
    TitleBox chartName,pos={333,105},frame=0,title="Model preview",fStyle=1,fSize=17,fColor=(5400,13500,20100)
    TitleBox chartDetail,pos={334,136},frame=0,title="Choose a model and click Build model.",fStyle=0,fSize=11,fColor=(11800,17800,22200)
    TitleBox mainMetric,pos={334,493},frame=0,title="",fStyle=1,fSize=14,fColor=(1500,20800,23400)
    TitleBox subMetric,pos={334,524},frame=0,title="",fStyle=0,fSize=12,fColor=(5500,13500,20100)
    SetVariable selectedEvent,pos={333,564},size={136,21},title="Event ID",value=picked,limits={1,10000000,1},fSize=12,proc=TNChanged
    TNButton("traceEvent","Trace",478,562,78)
    TNButton("eventsTable","Events",563,562,80)
    TNButton("scanTable","Scan table",650,562,102)
    TNButton("history","Run history",759,562,110)
    TNButton("exportData","Export data...",876,562,148)
    SetDrawEnv fillfgc=(54900,59800,61400),linethick=0
    DrawRect 0,614,1040,646
    TitleBox noteLine,pos={17,622},frame=0,title="",fStyle=0,fSize=12,fColor=(2000,16700,21100)
End

Function TNOptions()
    Wave Plan
    NVAR scaleUI
    KillWindow/Z TNOptionsPanel
    NewPanel/K=1/N=TNOptionsPanel/W=(72,60,718,658) as "BL2   |   Model settings"
    ModifyPanel fixedSize=1,expand=scaleUI,cbRGB=(62000,63400,64200)
    SetDrawEnv fillfgc=(3900,9400,15000),linethick=0
    DrawRect 0,0,646,52
    SetDrawEnv fillfgc=(3200,39800,36900),linethick=0
    DrawRect 0,0,7,52
    TitleBox labelA,pos={19,14},frame=0,title="Model settings",fStyle=1,fSize=18,fColor=(65535,65535,65535)
    TitleBox labelB,pos={216,19},frame=0,title="Lengths in mm     /     Angles in mrad unless marked",fStyle=0,fSize=12,fColor=(55000,61500,63900)
    GroupBox stackBox,pos={14,64},size={618,116},title="Electrode stack",fSize=12,fStyle=1
    PopupMenu Dimensions,pos={26,88},size={188,23},bodyWidth=188,title="",mode=(Plan[%Dimensions]+1),value="Nominal;Nico 2005 (II);Custom table;",proc=TNChoice,fSize=12
    SetVariable edEnds,pos={231,88},size={183,21},title="Per end",value=Plan[%Ends],limits={1,7,1},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edEdge,pos={429,88},size={190,21},title="Downstream edge",value=Plan[%Edge],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edLength,pos={26,126},size={188,21},title="Length",value=Plan[%Length],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edSpacer,pos={231,126},size={183,21},title="Gap",value=Plan[%Spacer],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edBore,pos={429,126},size={190,21},title="Bore radius",value=Plan[%Bore],limits={5,20,0},format="%.9g",fSize=12,proc=TNChanged
    GroupBox imageBox,pos={14,191},size={618,151},title="Beam image and radial sampling",fSize=12,fStyle=1
    PopupMenu Background,pos={26,214},size={188,23},bodyWidth=188,title="",mode=(Plan[%Background]+1),value="Border plane;Subtract level;No subtraction;Region plane;Region mean;",proc=TNChoice,fSize=12
    SetVariable edBorder,pos={231,214},size={183,21},title="Border (%)",value=Plan[%Border],limits={1,49,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edLevel,pos={429,214},size={190,21},title="Level",value=Plan[%Level],limits={-inf,inf,0},format="%.9g",fSize=12,proc=TNChanged
    PopupMenu Center,pos={26,253},size={188,23},bodyWidth=188,title="",mode=(Plan[%Center]+1),value="Demo center;Fit Gaussian;Manual center;",proc=TNChoice,fSize=12
    SetVariable edCenterX,pos={231,253},size={183,21},title="Center x (px)",value=Plan[%CenterX],limits={-inf,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edCenterY,pos={429,253},size={190,21},title="Center y (px)",value=Plan[%CenterY],limits={-inf,inf,0},format="%.9g",fSize=12,proc=TNChanged
    PopupMenu Weighting,pos={26,292},size={188,23},bodyWidth=188,title="",mode=(Plan[%Weighting]+1),value="Circular mean;Annular area;",proc=TNChoice,fSize=12
    SetVariable edLimit,pos={231,292},size={183,21},title="Edge (0 = full)",value=Plan[%Limit],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edPixel,pos={429,292},size={190,21},title="mm per pixel",value=Plan[%Pixel],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    GroupBox numBox,pos={14,355},size={618,170},title="Divergence and integration",fSize=12,fStyle=1
    PopupMenu AngleMode,pos={26,380},size={188,23},bodyWidth=188,title="",mode=(Plan[%AngleMode]+1),value="Direct mrad;Eq. 5.15;Exact atan2;",proc=TNChoice,fSize=12
    SetVariable edRadiusOne,pos={231,380},size={183,21},title="Upstream r1",value=Plan[%RadiusOne],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edR2,pos={429,380},size={190,21},title="Downstream r2",value=Plan[%R2],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edBaseline,pos={26,415},size={188,21},title="Separation",value=Plan[%Baseline],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edPlaneZ,pos={231,415},size={183,21},title="Source z",value=Plan[%PlaneZ],limits={-inf,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edMesh,pos={429,415},size={190,21},title="Mesh spacing",value=Plan[%Mesh],limits={0.125,1,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edStartZ,pos={26,450},size={188,21},title="Birth min z",value=Plan[%StartZ],limits={0,400,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edEndZ,pos={231,450},size={183,21},title="Birth max z",value=Plan[%EndZ],limits={0,400,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edMaxSteps,pos={429,450},size={190,21},title="Max steps",value=Plan[%MaxSteps],limits={1,1000000,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edCeiling,pos={26,485},size={188,21},title="Vertex ceiling",value=Plan[%Ceiling],limits={1,10000000000,0},format="%.11g",fSize=12,proc=TNChanged
    SetVariable edPlotRadius,pos={231,485},size={183,21},title="Trace radius",value=Plan[%PlotRadius],limits={0,inf,0},format="%.9g",fSize=12,proc=TNChanged
    SetVariable edViewAngle,pos={429,485},size={190,21},title="Azimuth (deg)",value=Plan[%ViewAngle],limits={-inf,inf,0},format="%.9g",fSize=12,proc=TNChanged
    TNButton("tiff","Load TIFF...",19,548,108)
    TNButton("regions","Regions...",133,548,111)
    TNButton("folder","Field folder...",251,548,128)
    TNButton("build","Build model",385,548,130)
    Button build,fColor=(5200,30600,31100),valueColor=(1600,12500,16000),fStyle=1
    TNButton("closeOpt","Close",521,548,105)
End

Function TNStudyPanel()
    Wave Plan
    NVAR scaleUI
    KillWindow/Z TNStudy
    NewPanel/K=1/N=TNStudy/W=(60,48,760,641) as "BL2   |   Simulation study"
    ModifyPanel fixedSize=1,expand=scaleUI,cbRGB=(62000,63400,64200)
    SetDrawEnv fillfgc=(3900,9400,15000),linethick=0
    DrawRect 0,0,700,48
    TitleBox headingStudy,pos={20,11},frame=0,title="Simulation study",fStyle=1,fSize=17,fColor=(65535,65535,65535)
    TitleBox familyStudy,pos={222,15},frame=0,title="",fSize=12,fColor=(55000,61500,63900)
    GroupBox endsBox,pos={14,60},size={672,134},title="End potentials and electrode dimensions",fSize=12,fStyle=1
    SetVariable svDoorV,pos={28,86},size={196,22},title="Door (V)",value=Plan[%DoorV],limits={0,5000,0},format="%.9g",proc=TNChanged
    SetVariable svMirrorV,pos={240,86},size={207,22},title="Mirror (V)",value=Plan[%MirrorV],limits={0,5000,0},format="%.9g",proc=TNChanged
    TNButton("equalV","Both ends at 800 V",464,83,206)
    TNButton("nominal","Nominal",27,119,87)
    TNButton("nico","Use Nico",120,119,95)
    TNButton("nicoTable","Nico table",221,119,104)
    TNButton("dimensions","Lengths...",331,119,115)
    TNButton("build","Build",452,119,80)
    TNButton("stack","Electrodes",540,119,130)
    TitleBox geoNote,pos={28,157},frame=0,title="",fSize=11
    GroupBox statisticsBox,pos={14,206},size={672,157},title="Sampling and event storage",fSize=12,fStyle=1
    PopupMenu CountsOnly,pos={27,233},size={195,22},bodyWidth=195,title="",mode=(Plan[%CountsOnly]+1),value="Keep all events;Counts only;",proc=TNChoice
    SetVariable svIdeal,pos={233,233},size={219,22},title="Ideal target",value=Plan[%IdealGoal],limits={0,10000000000,0},format="%.11g",proc=TNChanged
    SetVariable svCap,pos={461,233},size={209,22},title="Ceiling",value=Plan[%Ceiling],limits={1,10000000000,0},format="%.11g",proc=TNChanged
    TNButton("small","1,000 vertices",27,270,143)
    TNButton("example5","5,000 trapped",178,270,145)
    TNButton("thesisN","Thesis targets",331,270,152)
    TNButton("sample","Run sample",493,270,177)
    TitleBox planning,pos={28,304},frame=0,title="",fSize=11,fColor=(2000,22000,24000)
    TitleBox targetHint,pos={28,330},frame=0,title="Ideal target 0 uses the main target. Scans keep counts. Event traces require Keep all events.",fSize=11
    GroupBox studyBox,pos={14,376},size={672,158},title="Scans and saved results",fSize=12,fStyle=1
    TNButton("suite","Chapter 5 cases",27,400,156)
    TNButton("compare","Field and beam",191,400,151)
    TNButton("scanTable","Scan table",350,400,137)
    TNButton("figure","Open graph",495,400,175)
    TNButton("folderOut","Output folder...",27,437,156)
    TNButton("automatic","Auto save",191,437,151)
    TNButton("saveRun","Save result",350,437,137)
    TNButton("exportData","Export table...",495,437,175)
    TitleBox archiveNote,pos={28,476},frame=0,title="",fSize=11,fColor=(2000,22000,24000)
    TNButton("beam3D","3D beam",27,501,156)
    TNButton("lines3D","3D field lines",191,501,151)
    TNButton("history","Run history",350,501,137)
    TNButton("allTSV","Export history...",495,501,175)
    TNButton("entries","Measured ratios",18,548,154)
    TNButton("fitScan","Fit with scan",182,548,151)
    TNButton("details","Full run log",343,548,183)
    TNButton("closeStudy","Close",536,548,145)
End

Function TNResetResults()
    NVAR prepared,ran,scanned,hasPath
    prepared=0
    ran=0
    scanned=0
    hasPath=0
    KillWindow/Z TNDimensions
    KillWindow/Z TNScene
    KillWindow/Z TNTable
    KillWindow/Z TNPanel#Plot
    if(WinType("TNPanel"))
        TitleBox chartName,win=TNPanel,title="Model changed"
        TitleBox chartDetail,win=TNPanel,title="Build the model or start a run to refresh this view."
        TitleBox mainMetric,win=TNPanel,title=""
        TitleBox subMetric,win=TNPanel,title=""
    endif
    TNProgress("Pending settings   /   earlier results are unavailable until recalculated")
End

Function TNRefresh()
    if(!WinType("TNPanel"))
        return 0
    endif
    NVAR caseNo,viewID,ran,scanned,hasImage,hasField,scanType
    SVAR notice
    Wave Plan,Totals,Faces,BeamStats
    String titleStr="",metric="",detail=""
    String fam=SelectString(Plan[%Family]==3,"Mark II","Mark III")
    Variable valid=TNCurrent(),manual=Plan[%AngleMode]==0
    sprintf titleStr,"%s    /    %d-%d-%d    /    door %d",fam,Plan[%Ends],Plan[%Central],Plan[%Ends],Plan[%Door]
    TitleBox identity,win=TNPanel,title=titleStr
    if(Plan[%Baseline]>0 || manual)
        sprintf titleStr,"%.6g mrad",1000*TNTheta(Plan)
    else
        titleStr="Check baseline"
    endif
    TitleBox angleRead,win=TNPanel,title=titleStr
    TitleBox noteLine,win=TNPanel,title=notice
    PopupMenu models,win=TNPanel,mode=(caseNo+1)
    PopupMenu views,win=TNPanel,mode=(viewID+1)
    PopupMenu Field,win=TNPanel,mode=(Plan[%Field]+1)
    PopupMenu Beam,win=TNPanel,mode=(Plan[%Beam]+1)
    PopupMenu Diverge,win=TNPanel,mode=(Plan[%Diverge]+1),disable=(Plan[%Beam] ? 0 : 2)
    PopupMenu SeedMode,win=TNPanel,mode=(Plan[%SeedMode]+1)
    SetVariable edSeed,win=TNPanel,disable=(Plan[%SeedMode] ? 2 : 0)
    PopupMenu StopRule,win=TNPanel,mode=(Plan[%StopRule]+1)
    SetVariable edAngle,win=TNPanel,disable=(Plan[%Diverge] && Plan[%Beam] && manual ? 0 : 2)
    SetVariable edTesla,win=TNPanel,disable=(Plan[%Field] ? 2 : 0)
    Button eventsTable,win=TNPanel,disable=(valid && ran==1 ? 0 : 2)
    Button traceEvent,win=TNPanel,disable=(valid && ran==1 ? 0 : 2)
    Button scanTable,win=TNPanel,disable=(valid && scanned ? 0 : 2)
    Button figure,win=TNPanel,disable=(valid ? 0 : 2)
    Button cloud,win=TNPanel,disable=(valid && ran==1 ? 0 : 2)
    Button orbit,win=TNPanel,disable=(valid && ran==1 ? 0 : 2)
    Button surface,win=TNPanel,disable=(valid ? 0 : 2)
    if(WinType("TNOptionsPanel"))
        PopupMenu Dimensions,win=TNOptionsPanel,mode=(Plan[%Dimensions]+1)
        PopupMenu Center,win=TNOptionsPanel,mode=(Plan[%Center]+1)
        PopupMenu Background,win=TNOptionsPanel,mode=(Plan[%Background]+1)
        PopupMenu Weighting,win=TNOptionsPanel,mode=(Plan[%Weighting]+1)
        PopupMenu AngleMode,win=TNOptionsPanel,mode=(Plan[%AngleMode]+1)
        SetVariable edLength,win=TNOptionsPanel,disable=(Plan[%Dimensions] ? 2 : 0)
        SetVariable edSpacer,win=TNOptionsPanel,disable=(Plan[%Dimensions] ? 2 : 0)
        SetVariable edCeiling,win=TNOptionsPanel,disable=(Plan[%StopRule] ? 0 : 2)
        SetVariable edCenterX,win=TNOptionsPanel,disable=(Plan[%Center]==2 ? 0 : 2)
        SetVariable edCenterY,win=TNOptionsPanel,disable=(Plan[%Center]==2 ? 0 : 2)
        SetVariable edLevel,win=TNOptionsPanel,disable=(Plan[%Background]==1 ? 0 : 2)
        SetVariable edBorder,win=TNOptionsPanel,disable=(Plan[%Background]==0 ? 0 : 2)
        SetVariable edR2,win=TNOptionsPanel,disable=(manual ? 2 : 0)
        SetVariable edBaseline,win=TNOptionsPanel,disable=(manual ? 2 : 0)
    endif
    if(WinType("TNStudy"))
        NVAR autoWrite
        SVAR lastFile
        String recordText,dLabel
        dLabel=StringFromList(Plan[%Dimensions],"Nominal;Nico 2005, Table I;Individual lengths;")
        sprintf recordText,"%s     %s     /     door %.6g V     /     mirror %.6g V",fam,dLabel,Plan[%DoorV],Plan[%MirrorV]
        TitleBox familyStudy,win=TNStudy,title=recordText
        recordText=SelectString(Plan[%Family]==3,"Nico 2005 uses 16 electrode lengths and 15 gaps, numbered from upstream.","Mark III dimensions are blinded. Enter all 12 lengths and 11 gaps before using Case 5.")
        TitleBox geoNote,win=TNStudy,title=recordText
        PopupMenu CountsOnly,win=TNStudy,mode=(Plan[%CountsOnly]+1)
        Button nico,win=TNStudy,disable=(Plan[%Family]==2 ? 0 : 2)
        Button beam3D,win=TNStudy,disable=(valid && Plan[%Beam] ? 0 : 2)
        Button lines3D,win=TNStudy,disable=(valid ? 0 : 2)
        Button stack,win=TNStudy,disable=(valid ? 0 : 2)
        Button scanTable,win=TNStudy,disable=(valid && scanned ? 0 : 2)
        NVAR historyRows
        Button details,win=TNStudy,disable=(historyRows ? 0 : 2)
        Button saveRun,win=TNStudy,disable=(valid && (ran || scanned) ? 0 : 2)
        SetVariable svCap,win=TNStudy,disable=(Plan[%StopRule] ? 0 : 2)
        recordText=SelectString(autoWrite,"Auto save off","Auto save on")
        Button automatic,win=TNStudy,title=recordText
        recordText="Each save creates a private Igor data file and a tab-delimited summary."
        if(strlen(lastFile))
            recordText="Last saved    "+lastFile+".pxp and .tsv"
        endif
        TitleBox archiveNote,win=TNStudy,title=recordText
        TNPlanCount()
    endif
    if(valid)
        sprintf metric,"Mirror   %.3f to %.3f mm       Door   %.3f to %.3f mm",Faces[0],Faces[1],Faces[2],Faces[3]
        sprintf detail,"Well center   %.3f mm       Omitted radial probability   %.5g%%",(Faces[1]+Faces[2])/2,100*BeamStats[2]
        if(ran)
            sprintf metric,"Vertices %.0f    Trapped %.0f    Up %.0f    Down %.0f    Unknown %.0f",Totals[4],Totals[1],Totals[2],Totals[3],Totals[0]
            if(Totals[7])
                sprintf detail,"Trapped fraction   %.7g ± %.3g       Seed   %d       Radial probability omitted   %.4g%%",Totals[8],Totals[9],Plan[%Seed],100*BeamStats[2]
            elseif(!Plan[%StopRule])
                sprintf detail,"Classification bounds   %.7g to %.7g     /     Unresolved events remain.",Totals[5],Totals[6]
            else
                detail="Target incomplete. No fraction or correction has been accepted."
            endif
        elseif(scanned)
            Wave/Z ScanData,ModelPairs
            metric=StringFromList(scanType,"Length scan    /    fixed door;Position scan    /    fixed well length;Independent repeat runs;Field and beam comparison;Chapter 5    /    cases by length;")
            if(scanType==4)
                detail="See the scan table for absolute differences, factors, uncertainties and vertex counts."
            elseif(scanType==3)
                detail="See the scan table for the four model combinations at each length."
            else
                detail=num2istr(DimSize(ScanData,0))+" settings    /    see the scan table for seeds, counts and statistical errors."
            endif
        endif
    endif
    TitleBox mainMetric,win=TNPanel,title=metric
    TitleBox subMetric,win=TNPanel,title=detail
End

Function TNData(which,writeIt)
    Variable which,writeIt
    NVAR ran,scanned,hasPath
    Wave Plan
    String choices="Settings;Electrodes;Beam rings;Sampled radial density;Potential map;Field profile;Recoil density;Events;Current sample;Trajectory;Scan;Raw image;Corrected image;Field lines;Background plane;Run history;Nico 2005 lengths;Background fit and regions;Background pixel mask;Full run details;"
    if(!which)
        which=1
        Prompt which,"Dataset",popup,choices
        DoPrompt "Trap data",which
        if(V_flag)
            return 0
        endif
    endif
    if(which==20)
        return TNHistoryView(writeIt ? 1 : 2)
    elseif(which==16)
        return TNHistoryView(writeIt)
    elseif(which==17)
        return TNNicoTable(writeIt)
    endif
    if(!TNCurrent())
        Abort "Build the current model before opening or saving a dataset."
    endif
    if((which==3 || which==4 || (which>=12 && which<=15 && which!=14) || which>=18) && !Plan[%Beam])
        Abort "The selected source is a line."
    endif
    if((which==8 && ran!=1) || (which==9 && !ran) || (which==10 && !hasPath) || (which==11 && !scanned))
        Abort "Generate that dataset with the current settings first."
    endif
    KillWindow/Z TNTable
    String caption=StringFromList(which-1,choices),dataName
    switch(which)
        case 1:
            Wave Applied,BeamStats
            Variable nSettings=numpnts(Applied)
            Make/O/T/N=(nSettings+3) SettingName
            Make/O/D/N=(nSettings+3) SettingValue
            SettingName[0,nSettings-1]=GetDimLabel(Applied,0,p)
            SettingValue[0,nSettings-1]=Applied[p]
            SettingName[nSettings]="EffectiveAngle_mrad"
            SettingName[nSettings+1]="SourceLimit_mm"
            SettingName[nSettings+2]="OmittedFraction"
            SettingValue[nSettings]=1000*TNTheta(Applied)
            SettingValue[nSettings+1]=BeamStats[3]
            SettingValue[nSettings+2]=BeamStats[2]
            if(writeIt)
                Save/J/I/W/M="\n" SettingName,SettingValue
            else
                Edit/K=1/N=TNTable SettingName,SettingValue as caption
            endif
            return 0
        case 2:
            Wave Electrode,LengthMM,GapMM,LowZ,HighZ,BiasV
            Make/O/D/N=(numpnts(Electrode),8) StackData
            StackData[][0]=Electrode[p]
            StackData[][1]=LengthMM[p]
            StackData[][2]=GapMM[p]
            StackData[][3]=LowZ[p]
            StackData[][4]=HighZ[p]
            StackData[][5]=BiasV[p]
            StackData[][6]=(LowZ[p]+HighZ[p])/2
            StackData[][7]=0
            Variable firstD=Plan[%Door]-1,lastD=firstD+Plan[%Ends]-1,firstM=lastD+1+Plan[%Central]
            StackData[firstD,lastD][7]=1
            StackData[lastD+1,firstM-1][7]=2
            StackData[firstM,firstM+Plan[%Ends]-1][7]=3
            TNLabels(StackData,1,"Electrode;Length_mm;Gap_mm;Low_mm;High_mm;Voltage_V;Center_mm;GroupID;")
            caption="Electrodes  |  1 door, 2 central, 3 mirror, 0 outside"
            dataName="StackData"
            break
        case 3:
            Wave RingR,RingMean,FullPDF
            Make/O/D/N=(numpnts(RingR),3) Rings
            Rings[][0]=RingR[p]
            Rings[][1]=RingMean[p]
            Rings[][2]=FullPDF[p]
            TNLabels(Rings,1,"Radius_mm;Mean;PDF_per_mm;")
            dataName="Rings"
            break
        case 4:
            Wave BeamR,BeamPDF,BeamCDF
            Make/O/D/N=(numpnts(BeamR),3) DensityData
            DensityData[][0]=BeamR[p]
            DensityData[][1]=BeamPDF[p]
            DensityData[][2]=BeamCDF[p]
            TNLabels(DensityData,1,"Radius_mm;PDF_per_mm;CDF;")
            dataName="DensityData"
            break
        case 5:
            dataName="PhiZR"
            break
        case 6:
            Wave FieldMag,FieldX,FieldY,FieldZ
            Make/O/D/N=(numpnts(FieldMag),5) AxisData
            AxisData[][0]=p*Plan[%Mesh]
            AxisData[][1]=FieldX[p]
            AxisData[][2]=FieldY[p]
            AxisData[][3]=FieldZ[p]
            AxisData[][4]=FieldMag[p]
            TNLabels(AxisData,1,"Z_mm;Bx_T;By_T;Bz_T;Magnitude_T;")
            dataName="AxisData"
            break
        case 7:
            Wave RecoilPDF
            Make/O/D/N=(numpnts(RecoilPDF),2) RecoilData
            RecoilData[][0]=0.001*p
            RecoilData[][1]=RecoilPDF[p]
            TNLabels(RecoilData,1,"Energy_eV;PDF_per_eV;")
            dataName="RecoilData"
            break
        case 8:
            dataName="Events"
            break
        case 9:
            Wave Totals
            Make/O/D/N=(1,10) RunData=Totals[q]
            TNLabels(RunData,1,"Unknown;Trapped;Upstream;Downstream;Vertices;PLow;PHigh;Complete;Fraction;StdError;")
            dataName="RunData"
            break
        case 10:
            dataName="Trail"
            break
        case 11:
            NVAR scanType
            dataName=SelectString(scanType==3,"ScanData","ModelPairs")
            if(scanType==4)
                dataName="CaseData"
            endif
            break
        case 12:
            dataName="RawImage"
            break
        case 13:
            dataName="CleanImage"
            break
        case 14:
            Wave LineX,LineY,LineZ
            Make/O/D/N=(numpnts(LineZ),3) LinesXYZ
            LinesXYZ[][0]=LineX[p]
            LinesXYZ[][1]=LineY[p]
            LinesXYZ[][2]=LineZ[p]
            TNLabels(LinesXYZ,1,"X_mm;Y_mm;Z_mm;")
            dataName="LinesXYZ"
            break
        case 18:
            Wave BgFit,Regions
            Make/O/D/N=(8,9) RegionData=NaN
            TNLabels(RegionData,1,"BoxID;Xmin_px;Xmax_px;Ymin_px;Ymax_px;Offset00;SlopeX;SlopeY;PixelCount;")
            if(Plan[%Background]>=3)
                RegionData[][0]=numtype(Regions[p][0]) ? NaN : p+1
                RegionData[][1,4]=Regions[p][q-1]
            endif
            RegionData[0][5,8]=BgFit[q-5]
            dataName="RegionData"
            break
        case 19:
            dataName="BgMask"
            break
        case 15:
            dataName="PlaneImage"
            break
    endswitch
    Wave sourceW=$dataName
    if(writeIt)
        if(which==5 || (which>=12 && which<=15 && which!=14) || which==19)
            Save/J/I/U={0,1,0,1}/M="\n" sourceW
        else
            Save/J/I/U={0,0,1,0}/M="\n" sourceW
        endif
    else
        Duplicate/O sourceW,TableCopy
        if(which==5 || (which>=12 && which<=15 && which!=14) || which==19)
            Edit/K=1/N=TNTable TableCopy as caption
        else
            Edit/K=1/N=TNTable TableCopy.ld as caption
        endif
    endif
End

Function TNClick(ba) : ButtonControl
    STRUCT WMButtonAction &ba
    if(ba.eventCode==2)
        TNAction(ba.ctrlName)
    endif
    return 0
End

Function TNChoice(pa) : PopupMenuControl
    STRUCT WMPopupAction &pa
    if(pa.eventCode==2)
        TNAction("pick:"+pa.ctrlName+":"+num2istr(pa.popNum-1))
    endif
    return 0
End

Function TNChanged(sva) : SetVariableControl
    STRUCT WMSetVariableAction &sva
    if(sva.eventCode>=1 && sva.eventCode<=3)
        TNAction("edit:"+sva.ctrlName)
    endif
    return 0
End

Function TNDispatch(cmd)
    String cmd
    Wave Plan
    NVAR prepared,ran,scanned,caseNo,scaleUI,viewID,hasPath,hasImage
    SVAR notice
    NVAR autoWrite
    String keyName,baseDir
    Variable choice,idx,pct=100*scaleUI
    if(cmpstr(cmd,"savegraph")==0)
        return TNPublish()
    endif
    if(!WinType("TNPanel"))
        TNPanelMake()
    endif
    if(StringMatch(cmd,"edit:*"))
        keyName=StringFromList(1,cmd,":")
        if(cmpstr(keyName,"selectedEvent")==0)
            hasPath=0
            KillWindow/Z TNScene
            if(viewID==14 || viewID==15 || viewID==22 || viewID==23)
                KillWindow/Z TNPanel#Plot
                TitleBox chartDetail,win=TNPanel,title="Select Trace to follow this event."
            endif
            return 0
        endif
        if(WhichListItem(keyName,"edGoal;svIdeal;")>=0)
            Plan[%ThesisMode]=0
        endif
        if(cmpstr(keyName,"edBorder")==0 && Plan[%Center]==0 && Plan[%Border]!=16)
            Plan[%Center]=1
        endif
        if(WhichListItem(keyName,"edEnds;edLength;edSpacer;edEdge;edBore;edTesla;")>=0)
            caseNo=0
        endif
        TNResetResults()
        return 0
    endif
    if(StringMatch(cmd,"pick:*"))
        keyName=StringFromList(1,cmd,":")
        choice=str2num(StringFromList(2,cmd,":"))
        if(cmpstr(keyName,"views")==0)
            return TNPlot(choice,0)
        endif
        if(cmpstr(keyName,"models")==0)
            TNResetResults()
            if(choice)
                TNCase(choice)
            else
                caseNo=0
            endif
        else
            idx=FindDimLabel(Plan,0,keyName)
            if(idx<0)
                Abort "Unrecognized setting."
            endif
            if(cmpstr(keyName,"Center")==0 && choice==0 && (hasImage!=1 || Plan[%Background]!=0 || Plan[%Border]!=16))
                Abort "The saved center requires synthetic beam and a 16 percent border plane. Choose Fit or Manual."
            endif
            if(cmpstr(keyName,"Dimensions")==0 && choice==1 && Plan[%Family]!=2)
                Abort "Nico 2005 applies to Mark II only."
            endif
            if(cmpstr(keyName,"Background")==0 && choice>=3)
                Wave Regions
                if(numtype(Regions[0][0]))
                    TNRegionWindow()
                    return 0
                endif
            endif
            TNResetResults()
            Plan[idx]=choice
            if(cmpstr(keyName,"StopRule")==0 || cmpstr(keyName,"CountsOnly")==0)
                Plan[%ThesisMode]=0
            endif
            if(WhichListItem(keyName,"Beam;Field;Diverge;Dimensions;")>=0)
                caseNo=0
            endif
            if(cmpstr(keyName,"Background")==0 && choice && !Plan[%Center])
                Plan[%Center]=1
            endif
        endif
        return 0
    endif
    // A scan gets one starting seed. Redrawing a figure never advances it.
    if(Plan[%SeedMode] && WhichListItem(cmd,"sample;lengths;positions;repeatRuns;compare;suite;")>=0)
        Plan[%Seed]=1+mod(Plan[%Seed]-1+1+mod(floor(5e8*(1+enoise(1,3)))+ticks,999999999),1000000000)
    endif
    strswitch(cmd)
        case "regions":
            TNRegionWindow()
            break
        case "bgInfo":
            TNData(18,0)
            break
        case "boxAdd":
        case "boxExact":
        case "boxClear":
        case "boxBack":
        case "boxPlane":
        case "boxMean":
            TNBoxEdit(cmd)
            break
        case "nicoTable":
            TNNicoTable(0)
            break
        case "history":
            TNHistoryView(0)
            break
        case "details":
            TNHistoryView(2)
            break
        case "allTSV":
            TNHistoryView(1)
            break
        case "open":
            DoWindow/F TNPanel
            if(!TNCurrent())
                TNResetResults()
                TNBuild()
                TNProgress("Model ready. Run a sample or choose a plot.")
            endif
            TNPlot(0,0)
            break
        case "load":
            KillWindow/Z TNRegionView
            TNResetResults()
            baseDir=ParseFilePath(1,FunctionPath(""),":",1,0)+"Inputs:"
            TNFieldLoad(baseDir)
            TNReference(baseDir)
            TNCase(Plan[%Family]==2 ? 5 : 4)
            TNBuild()
            TNPlot(7,0)
            TNProgress("synthetic beam image 1 and nine field tables loaded. Check the angle and source radius before running.")
            break
        case "folder":
            NewPath/O/Q TNMapPath
            if(V_flag)
                return 0
            endif
            PathInfo TNMapPath
            baseDir=S_path
            TNResetResults()
            TNFieldLoad(baseDir)
            Plan[%Field]=1
            caseNo=0
            TNProgress("Calculated field loaded. Build the model to apply it.")
            break
        case "tiff":
            if(TNImportImage()==0)
                KillWindow/Z TNRegionView
                TNResetResults()
                caseNo=0
                TNProgress("TIFF loaded. Verify the pixel pitch, crop, center and background.")
            endif
            break
        case "second":
        case "third":
            TNResetResults()
            TNDefaults(cmpstr(cmd,"second")==0 ? 2 : 3)
            TNBuild()
            TNPlot(0,0)
            TNProgress("Nominal stack restored. Select a case or use Load inputs.")
            break
        case "build":
            TNResetResults()
            TNProgress("Calculating fields and source...")
            TNBuild()
            TNPlot(0,0)
            TNProgress("Model ready. Run a sample or choose a plot.")
            break
        case "sample":
            TNResetResults()
            TNProgress("Sampling recoil protons...")
            TNRun()
            TNAutoSave()
            if(ran==1)
                TNPlot(24,0)
            else
                TNPlot(0,0)
                TNHistoryView(0)
            endif
            break
        case "entries":
            TNEntries()
            break
        case "fitScan":
            TNRateFit()
            break
        case "compare":
            TNResetResults()
            TNCompare()
            TNAutoSave()
            TNPlot(0,0)
            TNData(11,0)
            break
        case "lengths":
        case "positions":
        case "repeatRuns":
            TNResetResults()
            TNScan(WhichListItem(cmd,"lengths;positions;repeatRuns;"))
            TNAutoSave()
            TNPlot(16,0)
            break
        case "checks":
            TNChecks()
            SetDataFolder root:Packages:BL2Demo13
            break
        case "study":
            TNStudyPanel()
            break
        case "closeStudy":
            KillWindow/Z TNStudy
            break
        case "folderOut":
            if(!TNOutputFolder())
                TNProgress("Private results folder selected. Use Save result or enable Auto save.")
            endif
            break
        case "automatic":
            if(!autoWrite)
                PathInfo TNOutput
                if(!V_flag)
                    if(TNOutputFolder())
                        return 0
                    endif
                endif
            endif
            autoWrite=!autoWrite
            break
        case "saveRun":
            TNWriteResult()
            break
        case "stack":
            TNData(2,0)
            break
        case "equalV":
            TNResetResults()
            Plan[%DoorV]=800
            Plan[%MirrorV]=800
            break
        case "small":
        case "example5":
        case "thesisN":
            TNResetResults()
            Plan[%ThesisMode]=0
            Plan[%CountsOnly]=0
            Plan[%StopRule]=0
            Plan[%Goal]=1000
            Plan[%IdealGoal]=0
            Plan[%Ceiling]=1000000
            if(cmpstr(cmd,"example5")==0)
                Plan[%StopRule]=1
                Plan[%Goal]=5000
            elseif(cmpstr(cmd,"thesisN")==0)
                Plan[%ThesisMode]=1
                Plan[%CountsOnly]=1
                Plan[%StopRule]=1
                Plan[%Goal]=50000000
                if(caseNo==1)
                    Plan[%Goal]=250000000
                endif
                Plan[%IdealGoal]=250000000
                Plan[%Ceiling]=3000000000
                TNProgress("Large run selected. Check the target before starting. Consider enabling Auto save.")
            endif
            break
        case "nominal":
        case "nico":
            TNResetResults()
            choice=cmpstr(cmd,"nico")==0
            if(Plan[%Dimensions]!=choice)
                caseNo=0
            endif
            Plan[%Dimensions]=choice
            TNBuild()
            TNPlot(26,0)
            TNData(2,0)
            TNProgress("Electrode positions and biases updated.")
            break
        case "suite":
            TNResetResults()
            TNCases()
            TNAutoSave()
            TNPlot(28,0)
            break
        case "options":
            TNOptions()
            break
        case "closeOpt":
            KillWindow/Z TNOptionsPanel
            break
        case "dimensions":
            TNResetResults()
            Plan[%Dimensions]=2
            caseNo=0
            KillWindow/Z TNDimensions
            Wave editable=$TNDimName(Plan)
            Edit/K=1/N=TNDimensions editable.ld as "Individual dimensions in mm   /   keep electrode numbers and final zero"
            break
        case "zoomUI":
            Prompt pct,"Panel size (%)"
            DoPrompt "Scale windows",pct
            if(!V_flag && pct>=65 && pct<=150)
                scaleUI=pct/100
                ModifyPanel/W=TNPanel expand=scaleUI
                if(WinType("TNStudy"))
                    ModifyPanel/W=TNStudy expand=scaleUI
                endif
                if(WinType("TNOptionsPanel"))
                    ModifyPanel/W=TNOptionsPanel expand=scaleUI
                endif
            endif
            break
        case "figure":
            TNPlot(viewID,1)
            break
        case "traceEvent":
            TNPlot(14,0)
            break
        case "lines3D":
        case "beam3D":
        case "surface":
        case "cloud":
        case "orbit":
            TNGizmo(cmd)
            break
        case "eventsTable":
            TNData(8,0)
            break
        case "scanTable":
            TNData(11,0)
            break
        case "tables":
            TNData(0,0)
            break
        case "exportData":
            TNData(0,1)
            break
    endswitch
    return 0
End

Function TNAction(cmd)
    String cmd
    DFREF previous=GetDataFolderDFR()
    Variable err,rc
    try
        TNInit()
        AbortOnRTE
        rc=TNDispatch(cmd)
        AbortOnRTE
        TNRefresh()
        AbortOnRTE
    catch
        err=GetRTError(1)
        if(DataFolderExists("root:Packages:BL2Demo13") && cmpstr(cmd,"open")!=0)
            SetDataFolder root:Packages:BL2Demo13
            TNRefresh()
        endif
        if(V_AbortCode==-1)
            TNProgress("Stopped by user. Rebuild before resuming an interrupted calculation.")
        endif
        if(err)
            Print "Proton trap   ",cmd,GetErrMessage(err,3)
            DoAlert 0,"Calculation interrupted. Check the history window for details."
        endif
        rc=-1
    endtry
    SetDataFolder previous
    return rc
End

// Keep experimental entries separate from the Monte Carlo data.
Function TNEntries()
    Wave/Z priorRatios=RateInput
    if(!WaveExists(priorRatios))
        Make/O/D/N=(16,6) RateInput=NaN
        TNLabels(RateInput,1,"Grounded;II_Ratio;II_SD;GroundedIII;III_Ratio;III_SD;")
        RateInput[][0]=p+1
        RateInput[][3]=p+1
    endif
    KillWindow/Z TNRateTable
    Wave editData=RateInput
    Edit/K=1/N=TNRateTable editData.ld as "Proton rate / monitor rate    |    enter ratios and standard errors by length"
End

Function TNLine(xx,yy,sd,pred,summary,idx)
    Wave xx,yy,sd,pred,summary
    Variable idx
    Variable ii,wt,sw=0,mx=0,my=0,den=0,crossVal=0,chi=0,nn=numpnts(xx)
    for(ii=0;ii<nn;ii+=1)
        wt=1/sd[ii]^2
        sw+=wt
        mx+=wt*xx[ii]
        my+=wt*yy[ii]
    endfor
    mx/=sw
    my/=sw
    for(ii=0;ii<nn;ii+=1)
        den+=((xx[ii]-mx)/sd[ii])^2
        crossVal+=(xx[ii]-mx)*(yy[ii]-my)/sd[ii]^2
    endfor
    if(numtype(den+crossVal+sw) || den<=0 || sw<=0)
        Abort "Cannot determine a slope. Check the uncertainties and length range."
    endif
    pred=my+(xx[p]-mx)*crossVal/den
    for(ii=0;ii<nn;ii+=1)
        chi+=((yy[ii]-pred[ii])/sd[ii])^2
    endfor
    summary[idx][0]=my-mx*crossVal/den
    summary[idx][1]=crossVal/den
    summary[idx][2]=sqrt(1/sw+mx^2/den)
    summary[idx][3]=sqrt(1/den)
    summary[idx][4]=-mx/den
    summary[idx][5]=chi
    summary[idx][6]=nn-2
End

Function TNRateFit()
    Wave Plan
    Wave/Z ledger=RateInput,ScanData
    NVAR scanned,scanType
    Variable jj,fam=Plan[%Family],col=1+3*(fam-2),ii,nn=0,ng,cc,errC,yy,sy
    String win
    String heading=SelectString(fam==3,"Mark II","Mark III")
    DFREF parentDF=GetDataFolderDFR()
    if(!WaveExists(ledger))
        Abort "Enter the proton to monitor rate ratios first."
    endif
    if(DimSize(ledger,0)!=16 || DimSize(ledger,1)!=6)
        Abort "The entry table must have 16 rows and six columns."
    endif
        if(!scanned || scanType!=0 || !TNCurrent())
            Abort "Run a length scan first."
        endif
        heading+="    /    current length scan"
    Make/FREE/D/N=(16,5) chosen
    for(ii=0;ii<16;ii+=1)
        yy=ledger[ii][col]
        sy=ledger[ii][col+1]
        if(numtype(yy)==2 && numtype(sy)==2)
            continue
        endif
        ng=ii+1
        if(numtype(yy+sy) || yy<=0 || sy<=0 || ledger[ii][col-1]!=ng)
            Abort "Keep the length columns in order. Each used row needs a positive ratio and error."
        endif
        cc=NaN
        errC=NaN
            for(jj=0;jj<DimSize(ScanData,0);jj+=1)
                if(ScanData[jj][1]==ng)
                    cc=ScanData[jj][23]
                    errC=ScanData[jj][24]
                endif
            endfor
        if(numtype(cc+errC) || cc<=0 || errC<0)
            Abort "Missing or invalid factor for length "+num2istr(ng)+"."
        endif
        chosen[nn][0]=ng
        chosen[nn][1]=yy
        chosen[nn][2]=sy
        chosen[nn][3]=cc
        chosen[nn][4]=errC
        nn+=1
    endfor
    if(nn<3)
        Abort "Supply at least three ratios for the selected trap."
    endif
    NewDataFolder/O/S root:Packages:BL2Demo13:Figures
    ii=1
    do
        win="TrapFig"+num2istr(ii)
        ii+=1
    while(WinType(win) || DataFolderExists(win))
    NewDataFolder/S $win
    Make/O/D/N=(nn) GroundCount=chosen[p][0],RawRate=chosen[p][1],RawSD=chosen[p][2],RawFit
    Make/O/D/N=(nn) AdjRate=RawRate[p]*chosen[p][3],AdjSD,AdjFit
    AdjSD=sqrt((RawSD[p]*chosen[p][3])^2+(RawRate[p]*chosen[p][4])^2)
    Make/O/D/N=(2,7) Slopes
    TNLabels(Slopes,0,"Original;Corrected;")
    TNLabels(Slopes,1,"Intercept;Slope;SDIntercept;SDSlope;Covariance;ChiSquare;DOF;")
    TNLine(GroundCount,RawRate,RawSD,RawFit,Slopes,0)
    TNLine(GroundCount,AdjRate,AdjSD,AdjFit,Slopes,1)
    Make/O/D/N=(nn,13) FitPoints
    FitPoints[][0,4]=chosen[p][q]
    FitPoints[][5]=AdjRate[p]
    FitPoints[][6]=AdjSD[p]
    FitPoints[][7]=RawFit[p]
    FitPoints[][8]=AdjFit[p]
    FitPoints[][9]=RawRate[p]-RawFit[p]
    FitPoints[][10]=AdjRate[p]-AdjFit[p]
    FitPoints[][11]=FitPoints[p][9]/RawSD[p]
    FitPoints[][12]=FitPoints[p][10]/AdjSD[p]
    TNLabels(FitPoints,1,"Grounded;Ratio;RatioSD;Factor;FactorSD;Adjusted;AdjustedSD;FitRaw;FitAdj;ResidualRaw;ResidualAdj;PullRaw;PullAdj;")
    Note FitPoints,heading
    Print win,heading
    if(Slopes[0][1]>0 && Slopes[1][1]>0)
        Print "Relative lifetime shift at fixed normalization   ",Slopes[0][1]/Slopes[1][1]-1
    endif
    Edit/K=1 Slopes.ld,FitPoints.ld as heading
    Display/K=1/N=$win/W=(50,55,770,525) RawRate,AdjRate,RawFit,AdjFit vs GroundCount as heading
    ModifyGraph mode(RawRate)=3,mode(AdjRate)=3,marker(RawRate)=8,marker(AdjRate)=19,msize=4
    ModifyGraph rgb(RawRate)=(53300,20400,5100),rgb(RawFit)=(53300,20400,5100),lstyle(RawFit)=2
    ModifyGraph rgb(AdjRate)=(1800,24900,30700),rgb(AdjFit)=(1800,24900,30700)
    ModifyGraph mirror=1,minor=1,tick=2,fSize=14,lsize=1.5
    ErrorBars RawRate Y,wave=(RawSD,RawSD)
    ErrorBars AdjRate Y,wave=(AdjSD,AdjSD)
    Label bottom "Grounded electrodes"
    Label left "Proton rate / monitor rate"
    Legend/C/N=KeyBox/F=0/E/A=MB "\\s(RawRate) Original    \\s(AdjRate) Corrected    \\s(RawFit) Original fit    \\s(AdjFit) Corrected fit"
    TextBox/C/N=Caption/F=0/E/A=MT heading
    SetDataFolder parentDF
End


Function TNScanStats(data,rowNo,outcome)
    Wave data,outcome
    Variable rowNo
    data[rowNo][%PLow]=outcome[5]
    data[rowNo][%PHigh]=outcome[6]
    data[rowNo][%Fraction]=outcome[8]
    data[rowNo][%SE]=outcome[9]
End


Function TNTest(ok,description)
    Variable ok
    String description
    if(ok && !numtype(ok))
        Print "Pass    "+description
        return 0
    endif
    Print "FAILED  "+description
    return 1
End

// Exercise the same drawing commands used by the panel and independent figures.
Function TNCheckPlot(vw)
    Variable vw
    String win=UniqueName("TNPlotTest",6,0)
    String expectedName=StringFromList(0,TNPlotNames(vw))
    String foundNames=""
    Variable ok=0,err
    try
        Display/K=1/N=$win/W=(80,80,540,370) as "BL2 graph check"
        AbortOnRTE
        TNDraw(vw,"Grounded electrodes",0)
        AbortOnRTE
        DoUpdate
        AbortOnRTE
        if(vw==1 || vw==4 || vw==5 || vw==6 || vw==10)
            foundNames=ImageNameList(win,";")
            ok=WhichListItem(expectedName,foundNames)>=0
            if(WhichListItem("ScaleBar",AnnotationList(win))<0)
                Print "Missing ScaleBar on "+expectedName
                ok=0
            endif
        else
            // Igor Pro 9, V-1044. Bit 0 includes ordinary traces.
            foundNames=TraceNameList(win,";",1)
            ok=WhichListItem(expectedName,foundNames)>=0
        endif
        if(WhichListItem(expectedName,foundNames)<0)
            Print "Expected "+expectedName+" in "+StringFromList(vw,TNViews)+". Igor listed ["+foundNames+"]"
        endif
    catch
        err=GetRTError(1)
        if(err)
            Print expectedName,GetErrMessage(err,3)
        endif
        ok=0
    endtry
    KillWindow/Z $win
    return TNTest(ok,StringFromList(vw,TNViews)+" graph")
End

Function TNCheckScene(cmd)
    String cmd
    String win=UniqueName("TNSceneTest",6,0)
    Variable ok=0,err
    try
        NewGizmo/K=1/N=$win/W=(80,80,540,370)
        AbortOnRTE
        TNDrawScene(cmd)
        AbortOnRTE
        DoUpdate
        AbortOnRTE
        ok=WinType(win)==17
    catch
        err=GetRTError(1)
        if(err)
            Print cmd,GetErrMessage(err,3)
        endif
        ok=0
    endtry
    KillWindow/Z $win
    return TNTest(ok,"Gizmo window and drawing commands for "+cmd)
End

Function TNChecks()
    DFREF prior=GetDataFolderDFR()
    NewDataFolder/O/S root:Packages:BL2Demo13:TestBench
    Make/O/D/N=(ItemsInList(TNKeys)) Plan
    TNLabels(Plan,0,TNKeys)
    TNBlankTables()
    Make/O/D/N=(8,4) Regions=NaN
    Variable/G historyRows=0,batchStart=0,scanned=0,scanType=0
    Make/O/D/N=4 Faces
    Make/O/D/N=10 FieldState=0
    Make/O/D/N=8 BeamStats=0
    Variable/G prepared=0,ran=0,picked=1,hasPath=0,stampRevision=-1
    String/G notice=""
    Variable/G caseNo=1,hasImage=0,hasField=0,modelRevision=0
    String/G imageOrigin="",beamID="",fieldOrigin=""
    Variable failures=0,ii,jj,theta,rho,gx,gy,dx,dy,worst=0,rc,byPos
    String baseDir=ParseFilePath(1,FunctionPath(""),":",1,0)+"Inputs:"
    hasImage=2
    Plan[%Pixel]=0.137
    TNDefaults(2)
    failures+=TNTest(Plan[%Pixel]==0.137 && Plan[%Center]==1,"Keep the imported pixel pitch on a trap change")
    hasImage=0
    TNDefaults(2)
    TNValidate(Plan)
    TNStack(Plan)
    failures+=TNTest(abs(Faces[0]-130)+abs(Faces[1]-191.8)+abs(Faces[2]-302.8)+abs(Faces[3]-364.6)<1e-8,"Mark II nominal faces")
    TNPotential(Plan)
    Wave PhiZR
    TNFieldPlots(Plan)
    Wave LineX,LineY,LineZ
    Variable lineOK=numpnts(LineZ)==3617,lineFirst
    if(lineOK)
        for(ii=0;ii<9;ii+=1)
            lineFirst=ii*402
            lineOK=lineOK && LineZ[lineFirst]==0 && LineZ[lineFirst+400]==400
            lineOK=lineOK && LineX[lineFirst+400]==ii-4 && LineY[lineFirst+400]==0
            if(ii>0)
                lineOK=lineOK && numtype(LineZ[lineFirst-1])==2
            endif
        endfor
    endif
    failures+=TNTest(lineOK,"Nine complete field lines with eight separators")
    failures+=TNTest(abs(PhiZR[260][0]-399.99305316678)<1e-6 && abs(PhiZR[500][0]-0.05023455125)<1e-6,"Potential at mirror edge and in well")
    Variable equalPoint=PhiZR[260][0],mirrorPoint
    Plan[%DoorV]=0
    TNStack(Plan)
    TNPotential(Plan)
    mirrorPoint=PhiZR[260][0]
    Wave BiasV
    failures+=TNTest(BiasV[0]==0 && BiasV[8]==800 && mirrorPoint>399,"Mirror alone is on the low z side")
    Plan[%DoorV]=800
    Plan[%MirrorV]=0
    TNStack(Plan)
    TNPotential(Plan)
    failures+=TNTest(BiasV[0]==800 && BiasV[8]==0 && abs(PhiZR[260][0]+mirrorPoint-equalPoint)<1e-7,"Independent end potentials add linearly")
    Plan[%MirrorV]=800
    TNStack(Plan)
    TNPotential(Plan)
    Make/FREE/D/N=(ItemsInList(TNHeaders)) ev=0
    ev[3]=250
    ev[6]=100
    ev[9]=sqrt(200*TNCharge/TNMass)
    rc=TNFollow(Plan,ev,0)
    failures+=TNTest(rc==1 && ev[18]>=1 && ev[19]>=1,"100 eV proton reflects at both ends")
    ev[3]=0
    ev[9]*=-1
    failures+=TNTest(TNFollow(Plan,ev,0)==3,"Downstream escape at birth")
    ev[3]=400
    ev[9]*=-1
    failures+=TNTest(TNFollow(Plan,ev,0)==2,"Upstream escape at birth")
    Plan[%Central]=6
    TNStack(Plan)
    failures+=TNTest(abs(Faces[0]-108.4)+abs(Faces[3]-364.6)<1e-8,"Length scan holds the door fixed")
    Plan[%Door]=2
    TNStack(Plan)
    failures+=TNTest(abs(Faces[0]-86.8)+abs(Faces[3]-343)<1e-8,"Position scan moves both ends")
    TNDefaults(2)
    Plan[%Dimensions]=1
    TNStack(Plan)
    failures+=TNTest(abs(Faces[0]-129.834)+abs(Faces[1]-191.630)+abs(Faces[2]-302.559)+abs(Faces[3]-364.289)<1e-8,"Mark II individual dimensions")
    TNDefaults(3)
    TNStack(Plan)
    failures+=TNTest(abs(Faces[0]-213.8)+abs(Faces[1]-271.8)+abs(Faces[2]-339.4)+abs(Faces[3]-397.4)<1e-8,"Mark III nominal faces")
    Wave MarkIII_mm
    failures+=TNTest(numtype(MarkIII_mm[0][1])==2 && MarkIII_mm[11][2]==0,"Mark III measurements start blank")
    MarkIII_mm[][1]=26.6
    MarkIII_mm[0,10][2]=4.8
    MarkIII_mm[11][1]=26.5
    Plan[%Dimensions]=2
    TNStack(Plan)
    failures+=TNTest(abs(Faces[3]-397.3)<1e-8,"A downstream length change shifts the upstream face")
    Plan[%Dimensions]=0
    TNStack(Plan)
    for(ii=-1;ii<=1;ii+=1)
        for(jj=-1;jj<=1;jj+=1)
            dx=30000*ii
            dy=40000*jj
            TNGCenter(0,0,dx,dy,4.57,gx,gy)
            rho=1000*TNMass*sqrt(dx*dx+dy*dy)/(TNCharge*4.57)
            theta=0
            if(rho>0)
                theta=atan2(dy,dx)
            endif
            worst=max(worst,abs(gx-rho*sin(theta))+abs(gy+rho*cos(theta)))
        endfor
    endfor
    failures+=TNTest(worst<1e-12,"Guiding center in four quadrants, on both axes and at zero")
    TNGCenter(1,-2,-30000,40000,4.57,gx,gy)
    failures+=TNTest(gx>1 && gy>-2,"Negative vx and positive vy move the center right and up")
    TNGCenter(1,-2,0,-40000,4.57,gx,gy)
    failures+=TNTest(gx<1 && gy==-2,"Negative vy at vx zero moves the center left")
    TNGCenter(1,-2,0,0,4.57,gx,gy)
    failures+=TNTest(gx==1 && gy==-2,"Purely axial motion leaves the center at the birth point")
    Plan[%Beam]=1
    Plan[%Diverge]=1
    failures+=TNTest(abs(TNTheta(Plan)-0.0021)<1e-14,"Direct angle in mrad")
    Plan[%AngleMode]=1
    failures+=TNTest(abs(TNTheta(Plan)-3.62/1700)<1e-14,"Equation 5.15")
    Plan[%AngleMode]=2
    failures+=TNTest(abs(3.31+1700*tan(TNTheta(Plan))-6.93)<1e-10,"Exact angle at second image plane")
    TNRecoil()
    Wave RecoilPDF
    failures+=TNTest(abs(sum(RecoilPDF)*0.001-1)<1e-9 && abs(RecoilPDF[400000]-0.00179185845287)<1e-10,"Recoil normalization and density at 400 eV")
    Make/FREE/D/N=(12,13) flatTest=130+2*p-3*q,pixelTest
    Make/FREE/D/N=4 planeTest
    Make/FREE/D/N=(8,4) boxTest=NaN
    boxTest[0][0]=0
    boxTest[0][1]=3
    boxTest[0][2]=0
    boxTest[0][3]=3
    boxTest[1][0]=2
    boxTest[1][1]=6
    boxTest[1][2]=2
    boxTest[1][3]=5
    TNBackground(flatTest,boxTest,pixelTest,planeTest,3,16,0)
    failures+=TNTest(planeTest[3]==32,"Background rectangle overlap counted once")
    failures+=TNTest(abs(planeTest[0]-130)+abs(planeTest[1]-2)+abs(planeTest[2]+3)<1e-10,"Asymmetric plane with mixed xy term")
    TNBackground(flatTest,boxTest,pixelTest,planeTest,4,16,0)
    failures+=TNTest(abs(planeTest[0]-128.0)<1e-10 && !planeTest[1] && !planeTest[2],"Mean over the union of two rectangles")
    TNBackground(flatTest,boxTest,pixelTest,planeTest,1,16,12.5)
    failures+=TNTest(planeTest[0]==12.5 && !planeTest[3],"Fixed level uses no sampled pixels")
    TNReference(baseDir)
    TNBeam(Plan)
    Wave CleanImage,BgFit
    failures+=TNTest(abs(CleanImage[50][50]-51000)<1e-5,"Synthetic beam peak after subtraction")
    failures+=TNTest(abs(BgFit[1]-0.18)+abs(BgFit[2]+0.11)<1e-7,"Known slopes of the synthetic background")
    TNFieldLoad(baseDir)
    Plan[%Field]=1
    rc=TNField(Plan,FieldState,2,4,200,1)
    byPos=FieldState[1]
    rc+=TNField(Plan,FieldState,2,-4,200,1)
    failures+=TNTest(!rc && abs(byPos+FieldState[1])<1e-12 && abs(byPos)>0,"Odd By under y reflection")
    failures+=TNTest(TNField(Plan,FieldState,8.001,0,200,1)<0,"Reject extrapolation outside the field map")
    Make/FREE/D/N=(1,ItemsInList(TNScanKeys)) rows=NaN
    TNLabels(rows,1,TNScanKeys)
    Make/FREE/D/N=10 counts={0,25,50,25,100,0.25,0.25,1,0.25,0.04330127019}
    TNScanStats(rows,0,counts)
    failures+=TNTest(rows[0][16]==0.25 && rows[0][17]==counts[9],"Scan probability and standard error columns")
    Plan[%CenterX]=0
    Plan[%CenterY]=0
    Plan[%Goal]=32
    TNRun()
    Wave Totals,Events,Applied
    failures+=TNTest(Applied[%CenterX]==BeamStats[0] && Applied[%CenterY]==BeamStats[1] && abs(BeamStats[0]-50)<1e-8,"Record the applied synthetic beam center")
    failures+=TNTest(Totals[4]==32 && DimSize(Events,0)==32 && Totals[0]==0,"32 Mark III vertices and no unresolved events")
    TNReplay()
    // Small plotting fixtures. No scan result is taken from these waves.
    Make/O/D/N=3 ScanX=p+2,ScanP=0.1+0.03*p,ScanSD=0.01
    Make/O/D/N=3 FitLine=0.1+0.03*p,Deviation=0,ResidualSD=0.005
    Make/O/D/N=3 Correction=1+0.001*p,CorrSD=0.002
    Make/O/D/N=3 ScanN=1000+p*100,ScanT=100+p*10
    Make/O/D/N=(18,30) CaseData=0
    CaseData[][0]=2+floor(p/6)
    CaseData[][1]=1+mod(p,6)
    CaseData[][15]=0.1+0.01*p
    CaseData[][16]=0.002
    CaseData[][17]=0.001*mod(p,6)
    CaseData[][18]=0.0001
    CaseData[][19]=1-CaseData[p][17]
    CaseData[][20]=0.0002
    for(ii=0;ii<ItemsInList(TNViews);ii+=1)
        if(ii>=28)
            TNCaseTraces(ii)
        endif
        failures+=TNCheckPlot(ii)
    endfor
    // Use a short, nondegenerate path so this graphics check is independent of the sampled event.
    Make/O/D/N=(21,3) TrackXYZ
    TrackXYZ[][0]=cos(pi*p/10)
    TrackXYZ[][1]=sin(pi*p/10)
    TrackXYZ[][2]=200+p
    failures+=TNCheckScene("surface")
    failures+=TNCheckScene("cloud")
    failures+=TNCheckScene("orbit")
    failures+=TNCheckScene("beam3D")
    failures+=TNCheckScene("lines3D")
    Duplicate/FREE Events,firstRun
    TNRun()
    Wave HistoryValues
    Wave/T HistoryNames
    failures+=TNTest(historyRows==2 && HistoryValues[0][0]==1 && HistoryValues[1][0]==2,"Repeated runs append two distinct history rows")
    failures+=TNTest(cmpstr(HistoryNames[0][2],"1,2")==0 && cmpstr(HistoryNames[0][4],"5,6")==0,"Mark III electrode groups")
    failures+=TNTest(HistoryValues[0][4]==HistoryValues[0][5]+HistoryValues[0][6]+HistoryValues[0][7],"History reconciles trapped, escaped and unresolved counts")
    failures+=TNTest(abs(HistoryValues[0][24]-384.1)<1e-8 && abs(HistoryValues[0][32]-276.6)<1e-8,"First door center and downstream grounded face")
    failures+=TNTest(cmpstr(HistoryNames[0][19],beamID)==0 && strlen(beamID)>0,"Image ID matches the active exposure")
    failures+=TNTest(abs(HistoryValues[0][35]-1000*TNTheta(Plan))<1e-12,"Effective half-angle in milliradians")
    failures+=TNTest(HistoryValues[0][81]>0 && HistoryValues[0][80]>0,"Positive minimum and center potential")
    failures+=TNTest(HistoryValues[0][77]==Plan[%Seed] && HistoryValues[0][78]==Plan[%Seed]/1073741824,"Recorded batch seed and generator input")
    TNRows(1)
    Wave RunValues
    failures+=TNTest(DimSize(RunValues,0)==1 && RunValues[0][0]==2,"Save selects only the current calculation")
    Variable changed=0
    for(ii=0;ii<32;ii+=1)
        for(jj=0;jj<10;jj+=1)
            changed+=(Events[ii][jj]!=firstRun[ii][jj])
        endfor
    endfor
    failures+=TNTest(!changed && TNCurrent(),"Repeatable initial coordinates, velocities and energies")
    Plan[%DoorV]=850
    Plan[%MirrorV]=750
    Plan[%CountsOnly]=1
    Plan[%Goal]=12
    TNRun()
    TNRows(0)
    failures+=TNTest(historyRows==3 && RunValues[0][%DoorV]==800 && RunValues[2][%DoorV]==850 && RunValues[2][%MirrorV]==750,"New voltages leave earlier rows intact")
    failures+=TNTest(RunValues[2][4]==12 && RunValues[2][36]==0 && RunValues[0][36]==1,"Counts only and retained samples have distinct records")
    failures+=TNTest(DimSize(RunValues,1)==198 && DimSize(HistoryNames,1)==22,"Complete result schema")
    TNRows(0)
    failures+=TNTest(historyRows==3 && DimSize(RunValues,0)==3,"Reading history twice does not add a simulation")
    Plan[%AngleMode]=1
    failures+=TNTest(!TNCurrent(),"Changing the angle mode invalidates results")
    Make/FREE/D/N=4 tx=p+2,ty,ts=0.5,tp
    ty=1.5+2*tx[p]
    Make/FREE/D/N=(1,7) statsLine
    TNLine(tx,ty,ts,tp,statsLine,0)
    failures+=TNTest(abs(statsLine[0][1]-2)+abs(statsLine[0][0]-1.5)+abs(statsLine[0][3]-sqrt(0.05))<1e-9,"Weighted slope, intercept and absolute uncertainty")
    SetDataFolder prior
    Print "BL2 Trap 1.3.2    "+num2istr(86-failures)+" of 86 checks passed."
    if(failures)
        DoAlert 0,num2istr(failures)+" of 86 checks failed. Review the history before using any results."
    else
        DoAlert 0,"All 86 checks passed. See the history for each comparison."
    endif
End
