let
    Raw = #table(
        type table [Id = text, Client = nullable text, Status = text, Amount = text, Date = text],
        {
            {" Q-01 ", " Анна ", " NEW ", "2200,00", "30.09.2026"},
            {"Q-01", "Анна", "new", "2200,00", "30.09.2026"},
            {"Q-02", "Иван", "confirmed", "3800,50", "01.10.2026"},
            {"Q-03", null, "new", "1500", "01.10.2026"},
            {"Q-04", "Елена", "visited", "ошибка", "02.10.2026"},
            {"Q-05", "Олег", "???", "100", "32.10.2026"}
        }
    ),
    Normalized = Table.TransformColumns(Raw, {
        {"Id", each Text.Upper(Text.Trim(_)), type text},
        {"Client", each if _ = null then null else Text.Trim(Text.Clean(_)), type nullable text},
        {"Status", each Text.Lower(Text.Trim(_)), type text}
    }),
    ParsedAmount = Table.AddColumn(Normalized, "AmountValue", each try Number.FromText([Amount], "ru-RU") otherwise null, type nullable number),
    ParsedDate = Table.AddColumn(ParsedAmount, "DateValue", each try Date.FromText([Date], [Format = "dd.MM.yyyy", Culture = "ru-RU"]) otherwise null, type nullable date),
    Checked = Table.AddColumn(ParsedDate, "Problem", each Text.Combine(List.RemoveNulls({
        if [Id] = "" then "ID пуст" else null,
        if [Client] = null or [Client] = "" then "Имя пусто" else null,
        if not List.Contains({"new", "confirmed", "visited"}, [Status]) then "Неизвестный статус" else null,
        if [AmountValue] = null or [AmountValue] < 0 then "Сумма неверна" else null,
        if [DateValue] = null then "Дата неверна" else null
    }), "; "), type text),
    Good = Table.SelectRows(Checked, each [Problem] = ""),
    Candidate = Table.SelectColumns(Good, {"Id", "Client", "Status", "AmountValue", "DateValue"}),
    Clean = Table.Distinct(Candidate),
    Rejected = Table.SelectRows(Checked, each [Problem] <> ""),
    Result = [
        Clean = Table.Sort(Clean, {{"Id", Order.Ascending}}),
        Rejected = Rejected,
        RemovedIdentical = Table.RowCount(Candidate) - Table.RowCount(Clean)
    ]
in
    Result
