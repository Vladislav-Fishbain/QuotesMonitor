#property strict
#include "..\..\Include\SecurityDTO.mqh"

namespace TestJsonReflection
  {
   bool Run()
     {
      Print("=== Юнит-тесты рефлексии JSON (JsonReflection.mqh + SecurityDTO.mqh) ===");
      int passed = 0, total = 0;

      // 1. Проверка пустого снимка рынка
      CMarketSnapshotDTO emptySnap;
      emptySnap.timestamp          = 1797514400;
      emptySnap.terminal_connected = false;
      string emptyJson = emptySnap.SerializeToJson();

      total++;
      if(StringFind(emptyJson, "\"timestamp\": 1797514400") >= 0 &&
         StringFind(emptyJson, "\"terminal_connected\": false") >= 0 &&
         StringFind(emptyJson, "\"securities\": []") >= 0)
        {
         Print("[PASS] Пустой CMarketSnapshotDTO корректно рефлексируется в JSON");
         passed++;
        }
      else
        {
         Print("[FAIL] Ошибка рефлексии пустого CMarketSnapshotDTO:\n", emptyJson);
        }

      // 2. Проверка группировки по категориям и nullable-полей
      CMarketSnapshotDTO snap;
      snap.timestamp          = 1797514426;
      snap.terminal_connected = true;

      CSecurityStatusDTO s1;
      s1.category         = "Forex";
      s1.symbol           = "EURUSD";
      s1.session_open     = true;
      s1.idle_sec         = 2;
      s1.avg_interval_sec = 0.45;
      snap.AddSecurity(s1);

      CSecurityStatusDTO s2;
      s2.category         = "Forex";
      s2.symbol           = "GBPUSD";
      s2.session_open     = false;
      s2.idle_sec         = -1;   // должно стать null
      s2.avg_interval_sec = -1.0; // должно стать null
      snap.AddSecurity(s2);

      CSecurityStatusDTO s3;
      s3.category         = "Metals";
      s3.symbol           = "XAUUSD";
      s3.session_open     = true;
      s3.idle_sec         = 0;
      s3.avg_interval_sec = 1.25;
      snap.AddSecurity(s3);

      string fullJson = snap.SerializeToJson();

      total++;
      bool hasForexGroup  = (StringFind(fullJson, "\"Forex\": [") >= 0);
      bool hasMetalsGroup = (StringFind(fullJson, "\"Metals\": [") >= 0);
      bool hasNulls       = (StringFind(fullJson, "\"idle_sec\": null") >= 0 && StringFind(fullJson, "\"avg_interval_sec\": null") >= 0);
      bool hasValues      = (StringFind(fullJson, "\"avg_interval_sec\": 0.45") >= 0 && StringFind(fullJson, "\"avg_interval_sec\": 1.25") >= 0);

      if(hasForexGroup && hasMetalsGroup && hasNulls && hasValues)
        {
         Print("[PASS] Группировка по категориям (Forex, Metals) и рефлексия null/double прошли успешно");
         passed++;
        }
      else
        {
         Print("[FAIL] Ошибка группировки или типов полей в JSON:\n", fullJson);
        }

      PrintFormat("=== ИТОГ ТЕСТОВ (JsonReflection): пройдено %d из %d ===", passed, total);
      return (passed == total);
     }
  }
