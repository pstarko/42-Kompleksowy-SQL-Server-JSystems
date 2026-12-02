--sys.dm_exec_cached_plans
Zwraca wiersz dla każdego planu kwerend, który jest buforowany przez SQL Server w celu szybszego wykonywania kwerend. Możesz użyć tego dynamicznego widoku zarządzania, aby znaleźć plany zapytań w pamięci podręcznej, tekst zapytania w pamięci podręcznej, ilość pamięci zajmowanej przez plany w pamięci podręcznej oraz liczbę ponownego użycia planów w pamięci podręcznej


--sys.dm_exec_sql_text
Zwraca tekst wsadu SQL, który jest identyfikowany przez określony handle_sql. Ta funkcja z wartościami przechowywanymi w tabeli zastępuje funkcję systemową fn_get_sql.

--sys.dm_exec_query_plan
Zwraca Showplan w formacie XML dla partii określonej przez uchwyt planu. 
Plan określony przez uchwyt planu może być albo przechowywany w pamięci podręcznej, albo aktualnie wykonywany.

--sys.dm_exec_query_stats
Zwraca zagregowane statystyki wydajności dla buforowanych planów zapytań w SQL Server. Widok zawiera jeden wiersz na instrukcję zapytania w ramach buforowanego planu, a czas życia wierszy jest powiązany z samym planem. Kiedy plan jest usuwany z pamięci podręcznej, odpowiednie wiersze są usuwane z tego widoku.

--sys.databases
Zawiera jeden wiersz na bazę danych w wystąpieniu programu SQL Server.

Jeśli baza danych nie jest ONLINE lub AUTO_CLOSE jest ustawione na ON i baza danych jest zamknięta, wartości niektórych kolumn mogą być NULL. 
Jeśli baza danych jest w trybie OFFLINE, odpowiedni wiersz nie jest widoczny dla użytkowników o niskich uprawnieniach. 
Aby zobaczyć odpowiedni wiersz, jeśli baza danych jest w trybie OFFLINE, użytkownik musi mieć co najmniej uprawnienie ALTER ANY DATABASE na poziomie serwera lub uprawnienie CREATE DATABASE w głównej bazie danych.













