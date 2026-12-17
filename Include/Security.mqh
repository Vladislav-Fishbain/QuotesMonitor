#property strict

#include "SessionManager.mqh"
#include "FeedDelayUtils.mqh"
#include "SecurityDTO.mqh"

enum ENUM_SECURITY_TYPE
  {
   SEC_TYPE_FOREX,
   SEC_TYPE_METALS,
   SEC_TYPE_INDEXES,
   SEC_TYPE_STOCKS,
   SEC_TYPE_CRYPTO,
   SEC_TYPE_OTHER
  };

class CSecurity
  {
protected:
   string             m_symbol;
   ENUM_SECURITY_TYPE m_type;
   string             m_categoryName;
   CSessionManager    m_sessionManager;
   CFeedDelayDetector m_delayDetector;

   double CalcAvgInterval(datetime currentSrvTime, int secSinceOpen, int windowSec, int feedDelaySec)
     {
      int effectiveWindow = (secSinceOpen > 0 && secSinceOpen < windowSec) ? secSinceOpen : windowSec;
      if(effectiveWindow <= 0) return -1.0;

      datetime adjustedTime = currentSrvTime - feedDelaySec;
      MqlTick ticks[];
      ulong fromMs = (ulong)(adjustedTime - effectiveWindow) * 1000;
      ulong toMs   = (ulong)adjustedTime * 1000;
      
      int count = CopyTicksRange(m_symbol, ticks, COPY_TICKS_ALL, fromMs, toMs);
      if(count <= 0) return -1.0;
      
      return (double)effectiveWindow / (double)count;
     }

public:
   CSecurity(const string sym, ENUM_SECURITY_TYPE type, const string categoryName, const CHolidayCache* holidayCache = NULL)
     {
      m_symbol       = sym;
      m_type         = type;
      m_categoryName = categoryName;
      m_sessionManager.SetHolidayCache(holidayCache);
     }
   virtual ~CSecurity() {}

   string             GetSymbol()   const { return m_symbol; }
   ENUM_SECURITY_TYPE GetType()     const { return m_type; }
   string             GetCategory() const { return m_categoryName; }

   virtual string GetHolidayRegion() const { return "GLOBAL_FX"; }

   virtual CSecurityStatusDTO EvaluateStatus(datetime currentSrvTime, bool isConnected, int windowSec)
     {
      CSecurityStatusDTO dto;
      dto.category = m_categoryName;
      dto.symbol   = m_symbol;

      int secSinceOpen = 0;
      dto.session_open = m_sessionManager.IsSessionOpen(m_symbol, currentSrvTime, GetHolidayRegion(), secSinceOpen, true);

      if(!dto.session_open || !isConnected)
         return dto;

      if(!SymbolInfoInteger(m_symbol, SYMBOL_SELECT))
         SymbolSelect(m_symbol, true);

      datetime realSrvTickTime = 0;
      int delaySec = m_delayDetector.GetRealServerTickTime(m_symbol, realSrvTickTime);

      if(realSrvTickTime > 0)
        {
         long idle = (long)(currentSrvTime - realSrvTickTime);
         dto.idle_sec = (idle < 0) ? 0 : idle;
        }

      if(dto.idle_sec >= 0 && dto.idle_sec <= windowSec)
         dto.avg_interval_sec = CalcAvgInterval(currentSrvTime, secSinceOpen, windowSec, delaySec);

      return dto;
     }
  };

class CForexSecurity : public CSecurity
  {
public:
   CForexSecurity(const string sym, const string cat, const CHolidayCache* cache = NULL)
      : CSecurity(sym, SEC_TYPE_FOREX, cat, cache) {}
   virtual string GetHolidayRegion() const override { return "GLOBAL_FX"; }
  };

class CMetalSecurity : public CSecurity
  {
public:
   CMetalSecurity(const string sym, const string cat, const CHolidayCache* cache = NULL)
      : CSecurity(sym, SEC_TYPE_METALS, cat, cache) {}
   virtual string GetHolidayRegion() const override { return "GLOBAL_FX"; }
  };

class CIndexSecurity : public CSecurity
  {
public:
   CIndexSecurity(const string sym, const string cat, const CHolidayCache* cache = NULL)
      : CSecurity(sym, SEC_TYPE_INDEXES, cat, cache) {}
   virtual string GetHolidayRegion() const override
     {
      string up = m_symbol;
      StringToUpper(up);
      if(StringFind(up, "DE") >= 0 || StringFind(up, "DAX") >= 0) return "DE";
      if(StringFind(up, "UK") >= 0 || StringFind(up, "FTSE") >= 0) return "GB";
      return "US";
     }
  };

class CStockSecurity : public CSecurity
  {
public:
   CStockSecurity(const string sym, const string cat, const CHolidayCache* cache = NULL)
      : CSecurity(sym, SEC_TYPE_STOCKS, cat, cache) {}
   virtual string GetHolidayRegion() const override { return "US"; }
  };

class CCryptoSecurity : public CSecurity
  {
public:
   CCryptoSecurity(const string sym, const string cat, const CHolidayCache* cache = NULL)
      : CSecurity(sym, SEC_TYPE_CRYPTO, cat, cache) {}
   virtual string GetHolidayRegion() const override { return "NONE"; }
  };

class CSecurityFactory
  {
private:
   static string ExtractRootCategory(const string fullPath)
     {
      int slashPos = StringFind(fullPath, "\\");
      return (slashPos > 0) ? StringSubstr(fullPath, 0, slashPos) : "Other";
     }

public:
   static CSecurity* Create(const string exactSym, const CHolidayCache* holidayCache = NULL)
     {
      string rawPath   = SymbolInfoString(exactSym, SYMBOL_PATH);
      string rootCat   = ExtractRootCategory(rawPath);
      string upperPath = rawPath;
      StringToUpper(upperPath);

      if(StringFind(upperPath, "FOREX") >= 0)  return new CForexSecurity(exactSym, rootCat, holidayCache);
      if(StringFind(upperPath, "METAL") >= 0)  return new CMetalSecurity(exactSym, rootCat, holidayCache);
      if(StringFind(upperPath, "INDEX") >= 0 || StringFind(upperPath, "INDICES") >= 0) return new CIndexSecurity(exactSym, rootCat, holidayCache);
      if(StringFind(upperPath, "NASDAQ") >= 0 || StringFind(upperPath, "NYSE") >= 0 || StringFind(upperPath, "STOCK") >= 0) return new CStockSecurity(exactSym, rootCat, holidayCache);
      if(StringFind(upperPath, "CRYPTO") >= 0) return new CCryptoSecurity(exactSym, rootCat, holidayCache);

      return new CSecurity(exactSym, SEC_TYPE_OTHER, rootCat, holidayCache);
     }
  };
