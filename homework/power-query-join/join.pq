let
    Leads = #table(
        type table [Id = text, Source = text, Phone = nullable text],
        {{"Q-01","SITE","demo-1"}, {"Q-02","site","demo-2"}, {" Q-03 ","vk",null}, {"Q-04","email","demo-4"}}
    ),
    CRM = #table(
        type table [Id = text, Status = text],
        {{"q-01","visited"}, {"Q-02","confirmed"}, {"Q-02","new"}, {"Q-99","new"}}
    ),
    Normalize = (input as table) as table => Table.TransformColumns(input, {{"Id", each Text.Upper(Text.Trim(_)), type text}}),
    Left = Normalize(Leads),
    Right = Normalize(CRM),
    Joined = Table.NestedJoin(Left, {"Id"}, Right, {"Id"}, "Matches", JoinKind.LeftOuter),
    Counts = Table.AddColumn(Joined, "CrmRows", each Table.RowCount([Matches]), Int64.Type),
    Status = Table.AddColumn(Counts, "CrmStatus", each if [CrmRows] = 1 then [Matches]{0}[Status] else null, type nullable text),
    Flags = Table.AddColumn(Status, "Problem", each Text.Combine(List.RemoveNulls({
        if [Phone] = null or Text.Trim([Phone]) = "" then "Нет контакта" else null,
        if [CrmRows] = 0 then "Не найдено в CRM" else null,
        if [CrmRows] > 1 then "Дубли в CRM" else null
    }), "; "), type text),
    Result = Table.RemoveColumns(Flags, {"Matches"}),
    Problems = Table.SelectRows(Result, each [Problem] <> ""),
    Orphans = Table.NestedJoin(Right, {"Id"}, Left, {"Id"}, "Match", JoinKind.LeftAnti)
in
    [Result = Result, Problems = Problems, OrphanCRM = Table.RemoveColumns(Orphans, {"Match"})]
