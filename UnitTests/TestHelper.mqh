#property strict

#include "..\Include\SessionUtils.mqh"

bool RunSessionCase(string caseName, string sym, datetime mockSrvTime, bool expectedOpen)
  {
   int secSinceOpen = 0;
   bool actualOpen = GetSessionStatusAtTime(sym, mockSrvTime, secSinceOpen);
   
   string timeStr = TimeToString(mockSrvTime, TIME_DATE|TIME_SECONDS);
   if(actualOpen == expectedOpen)
     {
      PrintFormat("[PASS] %s | %s (%s) -> session_open: %s (с открытия: %d сек)", 
                  caseName, sym, timeStr, actualOpen ? "true" : "false", secSinceOpen);
      return true;
     }
   else
     {
      PrintFormat("[FAIL] %s | %s (%s) -> Ожидалось: %s, Получено: %s", 
                  caseName, sym, timeStr, expectedOpen ? "true" : "false", actualOpen ? "true" : "false");
      return false;
     }
  }
