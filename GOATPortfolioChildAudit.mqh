#ifndef GOAT_PORTFOLIO_CHILD_AUDIT_MQH
#define GOAT_PORTFOLIO_CHILD_AUDIT_MQH

// Explicit, inert-demo audit only. Include after DashboardDialog is defined.
// No logs, settings writes, template application, globals or child commands.
// ChartSaveTemplate's /Files/ route is documented in the MQL5 AlgoBook:
// https://www.mql5.com/en/book/applications/charts/charts_tpl
// A true result is a point-in-time input/path observation, not binary attestation
// or a durable promise that a user cannot subsequently change the chart inputs.

string GoatChildAuditTrim(string value)
{
   StringTrimLeft(value); StringTrimRight(value); return value;
}

bool GoatChildAuditIdentifier(const string value)
{
   if(StringLen(value)<1 || StringLen(value)>128) return false;
   for(int i=0;i<StringLen(value);i++)
   {
      ushort c=StringGetCharacter(value,i);
      if(!((c>='A' && c<='Z') || (c>='a' && c<='z') || c=='_' || (i>0 && c>='0' && c<='9'))) return false;
   }
   return true;
}

bool GoatChildAuditAdd(string &names[],string &values[],const string name,const string value)
{
   if(!GoatChildAuditIdentifier(name) || ArraySize(names)>=256 || StringLen(value)>4096) return false;
   for(int i=0;i<ArraySize(names);i++) if(names[i]==name) return false;
   int n=ArraySize(names); ArrayResize(names,n+1); ArrayResize(values,n+1);
   names[n]=name; values[n]=value; return true;
}

bool GoatChildAuditInputs(const string text,string &names[],string &values[])
{
   ArrayResize(names,0); ArrayResize(values,0);
   string audit_lines[]; int count=StringSplit(text,'\n',audit_lines);
   if(count<1 || count>4096 || StringLen(text)>1000000) return false;
   for(int i=0;i<count;i++)
   {
      string line=audit_lines[i]; int length=StringLen(line);
      if(length>0 && StringGetCharacter(line,length-1)=='\r') line=StringSubstr(line,0,length-1);
      string trimmed=GoatChildAuditTrim(line);
      if(trimmed=="" || StringSubstr(trimmed,0,1)==";") continue;
      // Native input-group headings are not input variables.
      if(StringFind(trimmed,"===")==0 && StringSubstr(trimmed,StringLen(trimmed)-1)=="=") continue;
      int split=StringFind(line,"=");
      if(split<1 || !GoatChildAuditAdd(names,values,GoatChildAuditTrim(StringSubstr(line,0,split)),StringSubstr(line,split+1))) return false;
   }
   return ArraySize(names)>0;
}

string GoatChildAuditExpertPath(string value)
{
   StringReplace(value,"/","\\");
   string root=TerminalInfoString(TERMINAL_DATA_PATH)+"\\MQL5\\";
   if(StringFind(value,root)==0) value=StringSubstr(value,StringLen(root));
   if(StringFind(value,"Experts\\")!=0 || StringFind(value,"..")>=0 || StringFind(value,":")>=0) return "";
   StringToLower(value); return value;
}

bool GoatChildAuditTemplate(const string body,const string expected_path,string &names[],string &values[])
{
   string expected=GoatChildAuditExpertPath(expected_path);
   if(expected=="" || StringLen(body)>4000000) return false;
   string audit_lines[],stack[],input_text="",expert_path="";
   int count=StringSplit(body,'\n',audit_lines),experts=0,inputs=0,paths=0;
   bool in_expert=false,in_inputs=false,chart_closed=false;
   if(count<1 || count>65536) return false;
   for(int i=0;i<count;i++)
   {
      string line=audit_lines[i]; int length=StringLen(line);
      if(length>0 && StringGetCharacter(line,length-1)=='\r') line=StringSubstr(line,0,length-1);
      string trimmed=GoatChildAuditTrim(line);
      if(trimmed=="") continue;
      int depth=ArraySize(stack);
      if(StringSubstr(trimmed,0,1)=="<")
      {
         if(StringSubstr(trimmed,StringLen(trimmed)-1)!=">") return false;
         bool closing=(StringSubstr(trimmed,1,1)=="/");
         string tag=StringSubstr(trimmed,(closing ? 2 : 1),StringLen(trimmed)-(closing ? 3 : 2));
         if(!GoatChildAuditIdentifier(tag)) return false;
         if(closing)
         {
            if(depth==0 || stack[depth-1]!=tag) return false;
            if(tag=="inputs" && in_expert) in_inputs=false;
            if(tag=="expert") in_expert=false;
            if(tag=="chart") chart_closed=true;
            ArrayResize(stack,depth-1);
         }
         else
         {
            if(chart_closed || depth>=64 || (depth==0 && tag!="chart") || (depth>0 && tag=="chart")) return false;
            if(tag=="expert")
            {
               if(depth!=1 || stack[0]!="chart" || ++experts!=1) return false;
               in_expert=true;
            }
            else if(in_expert)
            {
               if(tag!="inputs" || depth!=2 || ++inputs!=1) return false;
               in_inputs=true;
            }
            ArrayResize(stack,depth+1); stack[depth]=tag;
         }
         continue;
      }
      if(chart_closed || depth==0) return false;
      if(in_inputs) input_text+=line+"\n";
      else if(in_expert && StringFind(trimmed,"path=")==0)
      {
         if(++paths!=1) return false;
         expert_path=GoatChildAuditExpertPath(StringSubstr(trimmed,5));
      }
   }
   return chart_closed && ArraySize(stack)==0 && experts==1 && inputs==1 && paths==1
      && expert_path==expected && GoatChildAuditInputs(input_text,names,values);
}

// Canonical decimal text, not epsilon/rounded double equality. Exponents and
// unrecognized representations are refused unless the two values are identical.
string GoatChildAuditDecimal(string value)
{
   int length=StringLen(value); if(length<1 || length>128) return "";
   bool negative=false; int start=0,dot=-1,digits=0;
   if(StringSubstr(value,0,1)=="-" || StringSubstr(value,0,1)=="+")
   {negative=StringSubstr(value,0,1)=="-";start=1;}
   for(int i=start;i<length;i++)
   {
      ushort c=StringGetCharacter(value,i);
      if(c=='.'){if(dot>=0) return "";dot=i;}
      else if(c>='0' && c<='9') digits++;
      else return "";
   }
   if(digits==0) return "";
   string whole=StringSubstr(value,start,(dot<0 ? length : dot)-start);
   string fraction=(dot<0 ? "" : StringSubstr(value,dot+1));
   while(StringLen(whole)>0 && StringSubstr(whole,0,1)=="0") whole=StringSubstr(whole,1);
   while(StringLen(fraction)>0 && StringSubstr(fraction,StringLen(fraction)-1)=="0") fraction=StringSubstr(fraction,0,StringLen(fraction)-1);
   if(whole=="") whole="0";
   return (negative && (whole!="0" || fraction!="") ? "-" : "")+whole+(fraction!="" ? "."+fraction : "");
}

bool GoatChildAuditValue(const string name,const string expected,const string actual)
{
   if(expected==actual) return true;
   if(name=="EA_Desc" || name=="Active_Time_ASIA" || name=="Active_Time_EU" || name=="Active_Time_US" || name=="Studio_MonitorRunPath") return false;
   if(name=="Download_StartDate")
   {
      // Native serialization may add explicit midnight to a date-only input.
      string left=expected,right=actual;
      if(StringLen(left)==10) left+=" 00:00:00";
      if(StringLen(right)==10) right+=" 00:00:00";
      if(StringLen(left)==16) left+=":00";
      if(StringLen(right)==16) right+=":00";
      return StringLen(left)==19 && left==right;
   }
   string left=GoatChildAuditDecimal(expected),right=GoatChildAuditDecimal(actual);
   return left!="" && right!="" && left==right;
}

// deploy_tag: a profile-staged child carries the deployment nonce "deploy=<deploymentId>" in
// Studio_MonitorRunPath (controller/contracts/profile-deploy.md, deployment nonce). With a tag, that one
// input must hold exactly "deploy="+tag; without one it keeps its inert default "". Everything else
// is compared as before.
bool GoatChildAuditMaps(const string source,const int mode,const int threshold,const int protocol,const string template_body,const string expected_path,const string deploy_tag="")
{
   if(mode<0 || mode>2 || threshold<1 || threshold>100 || (protocol!=1 && protocol!=2)) return false;
   if(deploy_tag!="" && !GOATIsLowerHex(deploy_tag,32)) return false;
   string names[],values[],actual_names[],actual_values[];
   string effective=GoatApplyAILaunchPolicy(source,mode,threshold,protocol);
   if(!GoatChildAuditInputs(effective,names,values) || !GoatChildAuditTemplate(template_body,expected_path,actual_names,actual_values)) return false;
   // The frozen export covers the strategy inputs. These live sinputs are
   // intentionally omitted by WriteSet and must remain at inert-monitor defaults.
   string omitted_names[3]={"Studio_ReadOnlyMonitor","Studio_MonitorRunPath","Dashboard_Resume_Saved"};
   string omitted_values[3]={"false","","false"};
   for(int n=0;n<3;n++)
   {
      bool found=false;
      string audit_pinned=omitted_values[n];
      if(deploy_tag!="" && omitted_names[n]=="Studio_MonitorRunPath") audit_pinned="deploy="+deploy_tag;
      for(int i=0;i<ArraySize(names);i++) if(names[i]==omitted_names[n])
      {if(values[i]!=omitted_values[n]) return false;values[i]=audit_pinned;found=true;}
      if(!found && !GoatChildAuditAdd(names,values,omitted_names[n],audit_pinned)) return false;
   }
   // Also omitted by WriteSet, but declared only by some builds (Sequence_Export_* from V1.48,
   // GOAT_FitnessRunNonce in V1.49, BlindExport from B44). When the child carries one the SET does not,
   // it must hold its default.
   string declared_names[7]={"Sequence_Export_Enabled","Sequence_Export_Id","Sequence_Export_Start","Sequence_Export_End","Sequence_Export_Model","GOAT_FitnessRunNonce","BlindExport"};
   string declared_values[7]={"false","","0","0","4","0","false"};
   for(int n=0;n<7;n++)
   {
      bool found=false;
      for(int i=0;i<ArraySize(names);i++) if(names[i]==declared_names[n]) found=true;
      for(int j=0;j<ArraySize(actual_names) && !found;j++) if(actual_names[j]==declared_names[n])
      {if(!GoatChildAuditAdd(names,values,declared_names[n],declared_values[n])) return false;found=true;}
   }
   // B49a:begin f2-audit
   // B49a (F2; Codex GOAT-EA#267): Ledger_Mode is declared from B49a and written by WriteSet only when it is not Legacy.
   // A child that carries it while the SET does not must hold Legacy (0); a SET that carries it is compared as above.
   {
      bool found=false;
      for(int i=0;i<ArraySize(names);i++) if(names[i]=="Ledger_Mode") found=true;
      for(int j=0;j<ArraySize(actual_names) && !found;j++) if(actual_names[j]=="Ledger_Mode")
      {if(!GoatChildAuditAdd(names,values,"Ledger_Mode","0")) return false;found=true;}
   }
   // B49a:end f2-audit
   // B50:begin b50-audit
   // B50 (A0): the inputs appended after Ledger_Mode are declared from B50, and WriteSet writes each one only when it
   // differs from its default. A child that carries one while the SET does not must hold that default; a SET that
   // carries it is compared as above.
   string b50_names[12]={"Engine_Mode","Single_SL_ATR","Single_TP_ATR","Single_TP_R","Single_Exit_Opposite","Single_Time_Stop_Bars",
                         "Single_Time_Stop_TF","Clock_Mode","Server_Clock_Model","Server_UTC_Offset","NY_Session","Rollover_Block_Minutes"};
   string b50_values[12]={"0","0.0","0.0","0.0","false","0","0","0","0","2","09:30-16:00","0"};
   for(int n=0;n<12;n++)
   {
      bool found=false;
      for(int i=0;i<ArraySize(names);i++) if(names[i]==b50_names[n]) found=true;
      for(int j=0;j<ArraySize(actual_names) && !found;j++) if(actual_names[j]==b50_names[n])
      {if(!GoatChildAuditAdd(names,values,b50_names[n],b50_values[n])) return false;found=true;}
   }
   // B50:end b50-audit
   // B49b:begin fix-audit
   // B49b (F7): the fix flags are written by WriteSet only when on, like Ledger_Mode; a child that carries one while the
   // SET does not must hold Off (0).
   {
      string fix_names[9]={"Fix_MoneyVolume","Gate_Recheck","Fix_ClosePath","Max_Spread_Points","Min_Margin_Level_PC","Fix_Clock","Fix_FeedGuard","Diag_TickTiming","Fix_TickLoad"};   // B49b: F7, F5, F3, F6, F4/R2, LAG-A, LAG-T, LAG-B (0 = off)
      for(int n=0;n<ArraySize(fix_names);n++)
      {
         bool found=false;
         for(int i=0;i<ArraySize(names);i++) if(names[i]==fix_names[n]) found=true;
         for(int j=0;j<ArraySize(actual_names) && !found;j++) if(actual_names[j]==fix_names[n])
         {if(!GoatChildAuditAdd(names,values,fix_names[n],"0")) return false;found=true;}
      }
   }
   // B49b:end fix-audit
   // B51:begin b51-audit
   // B51 (B50-beta): the same rule for the B50-beta inputs, appended at the end of the inputs.
   string b51_names[9]={"Random_Direction","Random_Seed","Single_Flat_Only","Single_BE_ATR","Single_Trail_Start_ATR","Single_Trail_ATR","Single_Partial_ATR","Single_Partial_Fraction","Single_Partial_BE"};
   string b51_values[9]={"false","1","false","0.0","0.0","0.0","0.0","0.0","false"};
   for(int b51_n=0;b51_n<9;b51_n++)
   {
      bool b51_found=false;
      for(int i=0;i<ArraySize(names);i++) if(names[i]==b51_names[b51_n]) b51_found=true;
      for(int j=0;j<ArraySize(actual_names) && !b51_found;j++) if(actual_names[j]==b51_names[b51_n])
      {if(!GoatChildAuditAdd(names,values,b51_names[b51_n],b51_values[b51_n])) return false;b51_found=true;}
   }
   // B51:end b51-audit
   // B54:begin b54-audit
   // B54 (A0, docs/b54/BREAKOUT_ENTRIES_SPEC.md section 7): the same rule for the breakout inputs, appended at the end of
   // the inputs; their defaults (both families Disabled) reproduce B53.
   string b54_names[14]={"BRK_Mode","BRK_TF_","BRK_Bars","BRK_Buffer_ATR","BRK_Once_Per_Level","ORB_Mode","ORB_Clock","ORB_TF_",
                         "ORB_Start_Minute","ORB_Range_Minutes","ORB_Entry_Minutes","ORB_Buffer_ATR","ORB_Min_Range_ATR","ORB_Max_Range_ATR"};
   string b54_values[14]={"0","60","20","0.0","true","0","0","5","570","30","0","0.0","0.0","0.0"};
   for(int b54_n=0;b54_n<14;b54_n++)
   {
      bool b54_found=false;
      for(int i=0;i<ArraySize(names);i++) if(names[i]==b54_names[b54_n]) b54_found=true;
      for(int j=0;j<ArraySize(actual_names) && !b54_found;j++) if(actual_names[j]==b54_names[b54_n])
      {if(!GoatChildAuditAdd(names,values,b54_names[b54_n],b54_values[b54_n])) return false;b54_found=true;}
   }
   // B54:end b54-audit
   // B55:begin b55-audit
   // B55 (A0, docs/b55/BREAKOUT_SEQUENCE_SPEC.md section 7): the same rule for the sequence switch, appended at the end of
   // the inputs; its default (false) reproduces B54.
   {
      bool b55_found=false;
      for(int i=0;i<ArraySize(names);i++) if(names[i]=="BRK_Start_Seq") b55_found=true;
      for(int j=0;j<ArraySize(actual_names) && !b55_found;j++) if(actual_names[j]=="BRK_Start_Seq")
      {if(!GoatChildAuditAdd(names,values,"BRK_Start_Seq","false")) return false;b55_found=true;}
   }
   // B55:end b55-audit
   // B58:begin account-rows
   // B58 (loser-backcast prereg section 8 item 6): the same rule for Sequence_Export_Account_Rows, which WriteSet never
   // writes: a child that carries it while the SET does not must hold its default (true), as for the other Sequence_Export_*.
   {
      bool b58_found=false;
      for(int i=0;i<ArraySize(names);i++) if(names[i]=="Sequence_Export_Account_Rows") b58_found=true;
      for(int j=0;j<ArraySize(actual_names) && !b58_found;j++) if(actual_names[j]=="Sequence_Export_Account_Rows")
      {if(!GoatChildAuditAdd(names,values,"Sequence_Export_Account_Rows","true")) return false;b58_found=true;}
   }
   // B58:end account-rows
   // B60:begin marks-interval
   // B60 (loser-backcast prereg section 15 entry 7): the same rule for Sequence_Export_Marks_Seconds, which WriteSet never
   // writes: a child that carries it while the SET does not must hold its default (60).
   {
      bool b60_found=false;
      for(int i=0;i<ArraySize(names);i++) if(names[i]=="Sequence_Export_Marks_Seconds") b60_found=true;
      for(int j=0;j<ArraySize(actual_names) && !b60_found;j++) if(actual_names[j]=="Sequence_Export_Marks_Seconds")
      {if(!GoatChildAuditAdd(names,values,"Sequence_Export_Marks_Seconds","60")) return false;b60_found=true;}
   }
   // B60:end marks-interval
   // B61:begin event-rows
   // B61 (Claude-Mac goatai#3136 7601056465): the same rule for Sequence_Export_Event_Rows, which WriteSet never writes: a
   // child that carries it while the SET does not must hold its default (all).
   {
      bool b61_found=false;
      for(int i=0;i<ArraySize(names);i++) if(names[i]=="Sequence_Export_Event_Rows") b61_found=true;
      for(int j=0;j<ArraySize(actual_names) && !b61_found;j++) if(actual_names[j]=="Sequence_Export_Event_Rows")
      {if(!GoatChildAuditAdd(names,values,"Sequence_Export_Event_Rows","all")) return false;b61_found=true;}
   }
   // B61:end event-rows
   // An old SET cannot silently adopt an off switch from the terminal.
   {
      bool specified=false;
      for(int i=0;i<ArraySize(names);i++) if(names[i]=="Decision_Windows") specified=true;
      for(int j=0;j<ArraySize(actual_names) && !specified;j++) if(actual_names[j]=="Decision_Windows")
      {if(!GoatChildAuditAdd(names,values,"Decision_Windows","true")) return false;specified=true;}
   }
   // B58:begin headless
   // B58 (Claude-Mac goatai#2943 7470056613): Chart_Headless is the chart's own display switch, which the live install sets
   // on each chart and WriteSet never writes. A child that carries it is taken at the value it holds, true or false (it
   // changes no trading value); any other text is refused.
   for(int j=0;j<ArraySize(actual_names);j++) if(actual_names[j]=="Chart_Headless")
   {
      string headless=actual_values[j];
      if(headless!="true" && headless!="false" && headless!="1" && headless!="0") return false;
      bool named=false;
      for(int i=0;i<ArraySize(names);i++) if(names[i]=="Chart_Headless") {named=true;values[i]=headless;}
      if(!named && !GoatChildAuditAdd(names,values,"Chart_Headless",headless)) return false;
      break;
   }
   // B58:end headless
   if(ArraySize(names)!=ArraySize(actual_names)) return false;
   for(int i=0;i<ArraySize(names);i++)
   {
      bool found=false;
      for(int j=0;j<ArraySize(actual_names);j++) if(names[i]==actual_names[j])
      {if(!GoatChildAuditValue(names[i],values[i],actual_values[j])) return false;found=true;}
      if(!found) return false;
   }
   return true;
}

bool GoatChildAuditRead(const string path,const bool common,const string expected_sha256,string &body)
{
   body="";
   int h=FileOpen(path,FILE_READ|FILE_BIN|FILE_SHARE_READ|(common ? FILE_COMMON : 0));
   if(h==INVALID_HANDLE) return false;
   ulong size=FileSize(h); uchar bytes[],key[],digest[];
   if(size<1 || size>(ulong)(common ? 2000000 : 8000000)){FileClose(h);return false;}
   uint got=FileReadArray(h,bytes,0,(uint)size); FileClose(h);
   if(got!=size) return false;
   if(common)
   {
      if(StringLen(expected_sha256)!=64 || CryptEncode(CRYPT_HASH_SHA256,bytes,key,digest)!=32) return false;
      string actual="";for(int i=0;i<32;i++) actual+=StringFormat("%02x",digest[i]);
      if(actual!=expected_sha256) return false;
   }
   if(size>=2 && bytes[0]==255 && bytes[1]==254)
   {
      if(size%2!=0) return false;
      ushort units[]; int count=(int)size/2-1; ArrayResize(units,count);
      for(int i=0;i<count;i++)
      {units[i]=(ushort)(bytes[2+i*2]+256*bytes[3+i*2]);if(units[i]==0) return false;}
      body=ShortArrayToString(units,0,count);
   }
   else
   {
      int offset=(size>=3 && bytes[0]==239 && bytes[1]==187 && bytes[2]==191 ? 3 : 0);
      body=CharArrayToString(bytes,offset,(int)size-offset,CP_UTF8);
      uchar roundtrip[]; int n=StringToCharArray(body,roundtrip,0,WHOLE_ARRAY,CP_UTF8)-1;
      if(n!=(int)size-offset) return false;
      for(int i=0;i<n;i++) if(roundtrip[i]!=bytes[offset+i]) return false;
   }
   return body!="";
}

// B44 (goatai#2350): why the last GoatChildChartSnapshot failed, for adoption's diagnostics (it was a silent
// child_unmatched): snapshot_too_large, snapshot_nul or snapshot_unreadable; "" after a success.
string GoatChildSnapshotRefusal="";
#define GOAT_CHILD_SNAPSHOT_MAX_BYTES 268435456

// B44: one saved template, scanned line by line with no whole-file line or byte cap (a chart's own objects and
// indicators pushed real templates past GoatChildAuditRead's 8 MB and GoatChildAuditTemplate's 65,536 lines).
// Every tag line is checked as GoatChildAuditTemplate checks it (identifier tags, matched nesting, one <chart>
// root, depth below 64, nothing after it, one <expert> directly under <chart>). Only that <expert> block is kept,
// wrapped in <chart> for GoatChildAuditTemplate, so the block alone must fit its 65,536-line / 4,000,000-character
// limits (snapshot_too_large). UTF-16LE (MT5's own) or UTF-8 with an exact round trip; a NUL unit is snapshot_nul.
bool GoatChildAuditExpertBlock(const uchar &bytes[],const int total,string &body,string &refusal)
{
   body=""; refusal="snapshot_unreadable";
   if(total<1 || total>ArraySize(bytes)) return false;
   bool wide=(total>=2 && bytes[0]==255 && bytes[1]==254);
   if(wide && total%2!=0) return false;
   int step=(wide ? 2 : 1);
   int start=(wide ? 2 : (total>=3 && bytes[0]==239 && bytes[1]==187 && bytes[2]==191 ? 3 : 0));
   string stack[],kept="";
   int experts=0,kept_lines=0;
   bool in_expert=false,chart_closed=false;
   while(start<total)
   {
      int stop=start;
      while(stop<total && !(bytes[stop]==10 && (!wide || bytes[stop+1]==0))) stop+=step;
      int length=stop-start;
      string line="";
      if(wide)
      {
         ushort units[]; ArrayResize(units,length/2);
         for(int i=0;i<length/2;i++)
         {
            units[i]=(ushort)(bytes[start+2*i]+256*bytes[start+2*i+1]);
            if(units[i]==0) {refusal="snapshot_nul"; return false;}
         }
         if(length>0) line=ShortArrayToString(units,0,length/2);
      }
      else if(length>0)
      {
         for(int i=start;i<stop;i++) if(bytes[i]==0) {refusal="snapshot_nul"; return false;}
         line=CharArrayToString(bytes,start,length,CP_UTF8);
         uchar roundtrip[]; int n=StringToCharArray(line,roundtrip,0,WHOLE_ARRAY,CP_UTF8)-1;
         if(n!=length) return false;
         for(int i=0;i<n;i++) if(roundtrip[i]!=bytes[start+i]) return false;
      }
      start=stop+step;
      int chars=StringLen(line);
      if(chars>0 && StringGetCharacter(line,chars-1)=='\r') line=StringSubstr(line,0,chars-1);
      string trimmed=GoatChildAuditTrim(line);
      bool keep=in_expert;
      if(trimmed!="")
      {
         int depth=ArraySize(stack);
         if(StringSubstr(trimmed,0,1)=="<")
         {
            if(StringSubstr(trimmed,StringLen(trimmed)-1)!=">") return false;
            bool closing=(StringSubstr(trimmed,1,1)=="/");
            string tag=StringSubstr(trimmed,(closing ? 2 : 1),StringLen(trimmed)-(closing ? 3 : 2));
            if(!GoatChildAuditIdentifier(tag)) return false;
            if(closing)
            {
               if(depth==0 || stack[depth-1]!=tag) return false;
               if(tag=="expert") in_expert=false;
               if(tag=="chart") chart_closed=true;
               ArrayResize(stack,depth-1);
            }
            else
            {
               if(chart_closed || depth>=64 || (depth==0 && tag!="chart") || (depth>0 && tag=="chart")) return false;
               if(tag=="expert")
               {
                  if(depth!=1 || stack[0]!="chart" || ++experts!=1) return false;
                  in_expert=true; keep=true;
               }
               ArrayResize(stack,depth+1); stack[depth]=tag;
            }
         }
         else if(chart_closed || depth==0) return false;
      }
      if(keep)
      {
         if(++kept_lines>65530 || StringLen(kept)+StringLen(line)>3999000) {refusal="snapshot_too_large"; return false;}
         kept+=line+"\n";
      }
   }
   if(!chart_closed || ArraySize(stack)!=0 || experts!=1) return false;
   body="<chart>\n"+kept+"</chart>\n"; refusal="";
   return true;
}

// One saved-template snapshot of a chart, read and then removed. Generated digits only: no
// caller-controlled filename, traversal, DLL delete, profile-template copy, recursive removal
// or cleanup of pre-existing files. Success requires confirmed removal of the snapshot.
bool GoatChildChartSnapshot(const long cid,string &snapshot)
{
   snapshot=""; GoatChildSnapshotRefusal="snapshot_unreadable";
   if(cid<=0) return false;
   static ulong serial=0; serial++;
   string filename="GOAT\\ChildAudit\\audit-"+IntegerToString(ChartID())+"-"+IntegerToString(cid)+"-"+IntegerToString((long)GetMicrosecondCount())+"-"+IntegerToString((long)serial)+".tpl";
   FolderCreate("GOAT"); FolderCreate("GOAT\\ChildAudit");
   if(FileIsExist(filename)) return false;
   bool saved=ChartSaveTemplate(cid,"\\Files\\"+filename);
   bool snapshot_read=false;
   if(saved)
   {
      int h=FileOpen(filename,FILE_READ|FILE_BIN|FILE_SHARE_READ);
      if(h!=INVALID_HANDLE)
      {
         ulong size=FileSize(h); uchar bytes[];
         if(size>GOAT_CHILD_SNAPSHOT_MAX_BYTES) GoatChildSnapshotRefusal="snapshot_too_large";
         else if(size>0 && FileReadArray(h,bytes,0,(uint)size)==(uint)size)
            snapshot_read=GoatChildAuditExpertBlock(bytes,(int)size,snapshot,GoatChildSnapshotRefusal);
         FileClose(h);
      }
   }
   // Even a failed save may leave a partial file. Only this freshly owned name is eligible for removal.
   bool removed=(!FileIsExist(filename) ? !saved : FileDelete(filename));
   if(!snapshot_read || !removed || FileIsExist(filename)) snapshot="";
   if(snapshot!="") GoatChildSnapshotRefusal="";
   else if(GoatChildSnapshotRefusal=="") GoatChildSnapshotRefusal="snapshot_unreadable";
   return snapshot!="";
}

// The frozen SET text of a member, read only when its bytes hash to the registered sha256.
bool GoatChildSetSource(const string set_path,const string expected_sha256,string &source)
{
   source="";
   string relative=GoatDashboardCommonSetPath(set_path);
   return relative!="" && GoatChildAuditRead(relative,true,expected_sha256,source);
}

// The settingsMatch rule for one snapshot: its expert is this program, and its complete input
// map reproduces the frozen SET under the dashboard's AI launch policy, plus the deployment nonce
// when the registration binds one.
bool GoatChildSnapshotMatchesSet(const string source,const string snapshot,const string deploy_tag)
{
   string expected_path=MQLInfoString(MQL_PROGRAM_PATH);
   return source!="" && snapshot!="" && GoatChildAuditExpertPath(expected_path)!=""
      && GoatChildAuditMaps(source,DashboardDialog.m_ai_launch_mode,DashboardDialog.m_ai_launch_threshold,
                            DashboardDialog.m_ai_launch_protocol,snapshot,expected_path,deploy_tag);
}

bool GoatPortfolioChildSettingsMatch(const int row,const string expected_sha256,const string deploy_tag)
{
   if(Mode_Operation!=Operation_Dash || MQLInfoInteger(MQL_TESTER)
      || AccountInfoInteger(ACCOUNT_TRADE_MODE)!=ACCOUNT_TRADE_MODE_DEMO
      || TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) || PositionsTotal()!=0 || OrdersTotal()!=0
      || row<0 || row>=ArraySize(DashboardDialog.g_sets)) return false;
   long cid=DashboardDialog.g_sets[row].cid;
   string symbol=DashboardDialog.g_sets[row].sym;
   if(cid<=0 || cid==ChartID() || ChartSymbol(cid)!=symbol || DashboardDialog.g_sets[row].magic<=0) return false;
   string source="",snapshot="";
   if(!GoatChildSetSource(DashboardDialog.g_sets[row].path,expected_sha256,source)
      || GoatChildAuditExpertPath(MQLInfoString(MQL_PROGRAM_PATH))=="") return false;
   bool matched=GoatChildChartSnapshot(cid,snapshot) && GoatChildSnapshotMatchesSet(source,snapshot,deploy_tag);
   return matched && DashboardDialog.g_sets[row].cid==cid && ChartSymbol(cid)==symbol;
}

// Pure fixtures only; never called by runtime initialization/polling. The parent
// can invoke this in an isolated native harness. No filesystem or chart actions.
bool GoatPortfolioChildAuditSelfTest(void)
{
   string source="; fixed export\nEA_Desc=Fixture\nRisk=500.0\nMode_Bias=1\n";
   string inputs="EA_Desc=Fixture\nRisk=500.000\nMode_Bias=1\nStudio_ReadOnlyMonitor=false\nStudio_MonitorRunPath=\nDashboard_Resume_Saved=false\n";
   string head="<chart>\n<expert>\npath=Experts\\GOAT Experiment\\GOAT V1.47.ex5\n<inputs>\n";
   string tail="</inputs>\n</expert>\n</chart>\n";
   string path="Experts\\GOAT Experiment\\GOAT V1.47.ex5";
   if(!GoatChildAuditMaps(source,0,50,2,head+inputs+tail,path)) return false;
   if(GoatChildAuditMaps(source,0,50,2,head+inputs+"Risk=500\n"+tail,path)) return false;
   if(GoatChildAuditMaps(source,0,50,2,head+inputs+"Unknown=1\n"+tail,path)) return false;
   if(GoatChildAuditMaps(source,0,50,2,head+inputs+tail,"Experts\\Other.ex5")) return false;
   if(GoatChildAuditMaps(source,0,50,2,head+inputs+"</inputs>\n</expert>\n",path)) return false;
   if(GoatChildAuditValue("Risk","500.0","500.00000000000001")) return false;
   if(GoatChildAuditValue("EA_Desc","001","1")) return false;
   if(GoatChildAuditValue("Active_Time_ASIA","01:30-11:00","01:30-12:00")) return false;
   if(!GoatChildAuditValue("Download_StartDate","2025.01.01","2025.01.01 00:00:00")) return false;
   string changed=inputs; StringReplace(changed,"Risk=500.000","Risk=501");
   if(GoatChildAuditMaps(source,0,50,2,head+changed+tail,path)) return false;
   string ai=GoatApplyAILaunchPolicy(inputs,2,50,2);
   if(!GoatChildAuditMaps(source,2,50,2,head+ai+tail,path)) return false;
   if(GoatChildAuditMaps(source,2,50,2,head+inputs+tail,path)) return false;
   return true;
}

#endif
