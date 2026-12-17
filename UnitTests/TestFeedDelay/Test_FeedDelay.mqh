#property strict
#include "..\..\Include\FeedDelayUtils.mqh"

namespace TestFeedDelay
  {
   bool AssertDelay(string caseName, int actualDelay, int expectedDelay)
     {
      if(actualDelay == expectedDelay)
        {
         PrintFormat("[PASS] %s -> delay: %d сек", caseName, actualDelay);
         return true;
        }
      else
        {
         PrintFormat("[FAIL] %s -> Ожидалось: %d сек, Получено: %d сек", caseName, expectedDelay, actualDelay);
         return false;
        }
     }

   bool Run()
     {
      Print("=== Юнит-тесты детектора задержки котировок (FeedDelayUtils.mqh) ===");
      CFeedDelayDetector detector;
      int passed = 0, total = 0;

      datetime t0 = D'2026.12.17 14:30:00';

      // 1. Живой инструмент (EURUSD) — время тика совпадает с сервером (delay = 0)
      total++;
      int d1 = detector.EvaluateDelay("EURUSD", t0, t0, 1.07000, 1.07002);
      if(AssertDelay("EURUSD: Инициализация без задержки", d1, 0)) passed++;

      // 2. Неликвидный инструмент (UK100) — прошёл час (t0 + 3600), но цена и тик НЕ менялись!
      // Delay должен остаться 0, а не превратиться в 3600!
      total++;
      int d2 = detector.EvaluateDelay("EURUSD", t0 + 3600, t0, 1.07000, 1.07002);
      if(AssertDelay("EURUSD: Стоит без тиков 1 час (delay не должен расти)", d2, 0)) passed++;

      // 3. Акция США с задержкой 15 минут (NVDA): сервер 14:30:00, тик 14:15:00 (lag = 900 сек)
      total++;
      int d3 = detector.EvaluateDelay("NVDA", t0, t0 - 900, 129.10, 129.15);
      if(AssertDelay("NVDA: Инициализация с задержкой 15 мин (900 сек)", d3, 900)) passed++;

      // 4. По NVDA прошёл ещё 1 час, тиков не было -> delay остаётся 900 сек
      total++;
      int d4 = detector.EvaluateDelay("NVDA", t0 + 3600, t0 - 900, 129.10, 129.15);
      if(AssertDelay("NVDA: Тишина 1 час (delay остаётся 900 сек)", d4, 900)) passed++;

      // 5. По NVDA пришёл НОВЫЙ тик в 15:30:00 с меткой 15:15:00 (цена изменилась) -> delay подтверждён как 900 сек
      total++;
      int d5 = detector.EvaluateDelay("NVDA", t0 + 3600, (t0 + 3600) - 900, 129.20, 129.25);
      if(AssertDelay("NVDA: Пришёл свежий тик с задержкой 15 мин", d5, 900)) passed++;

      // 6. Нестандартная задержка (например, 10 минут = 600 сек) калибруется при первом живом тике
      detector.Reset();
      detector.EvaluateDelay("CUSTOM", t0, t0 - 600, 100.0, 100.5); // старт (изначально 0, т.к. не 15 мин)
      total++;
      int d6 = detector.EvaluateDelay("CUSTOM", t0 + 10, (t0 + 10) - 600, 100.1, 100.6); // пришёл новый тик -> калибровка!
      if(AssertDelay("CUSTOM: Калибровка нестандартного лага 600 сек по новому тику", d6, 600)) passed++;

      // 7. Проверка расчёта реального времени сервера (тик 14:15:00 + delay 900 сек = 14:30:00)
      datetime realSrv = (t0 - 900) + d5;
      total++;
      if(realSrv == t0)
        {
         PrintFormat("[PASS] Компенсация времени: 14:15:00 + 900 сек = %s", TimeToString(realSrv, TIME_DATE|TIME_SECONDS));
         passed++;
        }
      else
        {
         PrintFormat("[FAIL] Компенсация времени: получено %s", TimeToString(realSrv, TIME_DATE|TIME_SECONDS));
        }

      PrintFormat("=== ИТОГ ТЕСТОВ (FeedDelayUtils): пройдено %d из %d ===", passed, total);
      return (passed == total);
     }
  }
