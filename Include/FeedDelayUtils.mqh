#property strict

struct SSymbolDelayCache
  {
   string   symbol;
   double   lastBid;
   double   lastAsk;
   datetime lastSrvTickTime;
   int      delaySec;
  };

class CFeedDelayDetector
  {
private:
   SSymbolDelayCache m_cache[];

   int FindIndex(const string sym)
     {
      int total = ArraySize(m_cache);
      for(int i = 0; i < total; i++)
         if(m_cache[i].symbol == sym)
            return i;
      return -1;
     }

public:
   void Reset()
     {
      ArrayResize(m_cache, 0);
     }

   // Чистая тестируемая логика расчёта delay по переданным параметрам
   int EvaluateDelay(const string sym, datetime srvNow, datetime srvTick, double bid, double ask, bool isConnected = true)
     {
      if(srvTick <= 0 || srvNow <= 0)
         return 0;

      int idx = FindIndex(sym);

      // 1. Первичная инициализация символа
      if(idx == -1)
        {
         idx = ArraySize(m_cache);
         ArrayResize(m_cache, idx + 1);
         m_cache[idx].symbol          = sym;
         m_cache[idx].lastBid         = bid;
         m_cache[idx].lastAsk         = ask;
         m_cache[idx].lastSrvTickTime = srvTick;

         long initDiff = (long)(srvNow - srvTick);
         m_cache[idx].delaySec = (initDiff >= 840 && initDiff <= 960) ? 900 : 0;
         return m_cache[idx].delaySec;
        }

      // 2. Проверка, пришёл ли новый тик (изменилась цена или серверная метка)
      bool hasNewTick = (srvTick != m_cache[idx].lastSrvTickTime) ||
                        (MathAbs(bid - m_cache[idx].lastBid) > 1e-10) ||
                        (MathAbs(ask - m_cache[idx].lastAsk) > 1e-10);

      if(hasNewTick && isConnected)
        {
         m_cache[idx].lastBid         = bid;
         m_cache[idx].lastAsk         = ask;
         m_cache[idx].lastSrvTickTime = srvTick;

         long exactLag = (long)(srvNow - srvTick);
         if(exactLag < 0) exactLag = 0;

         m_cache[idx].delaySec = (int)(MathRound((double)exactLag / 5.0) * 5);
        }

      return m_cache[idx].delaySec;
     }

   // Боевой метод: берёт живые данные символа из терминала через SymbolInfoTick
   int GetFeedDelaySec(const string sym)
     {
      MqlTick lastTick;
      if(!SymbolInfoTick(sym, lastTick) || lastTick.time <= 0)
         return 0;

      datetime srvNow = TimeTradeServer();
      if(srvNow <= 0)
         return 0;

      bool conn = (bool)TerminalInfoInteger(TERMINAL_CONNECTED);
      return EvaluateDelay(sym, srvNow, lastTick.time, lastTick.bid, lastTick.ask, conn);
     }

   // Возвращает delay и реальное время тика на сервере (с компенсацией delay)
   int GetRealServerTickTime(const string sym, datetime &outRealServerTime)
     {
      int delay = GetFeedDelaySec(sym);
      MqlTick lastTick;
      if(SymbolInfoTick(sym, lastTick) && lastTick.time > 0)
         outRealServerTime = lastTick.time + delay;
      else
         outRealServerTime = 0;
         
      return delay;
     }
  };
