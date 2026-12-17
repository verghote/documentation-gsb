use gsb;

drop function if exists miseEnFormeNomPrenom;


-- Création de la fonction miseEnFormeNomPrenom

delimiter $$

create function miseEnFormeNomPrenom(str varchar(255)) returns varchar(255)
    deterministic
begin
    declare i int default 1;
    declare len int;
    declare resultat varchar(255) default '';
    declare c char(1);
    declare prev char(1) default ' ';

    set len = char_length(str);

    while i <= len
        do
            set c = substring(str, i, 1);
            -- si caractère suivant un espace, apostrophe ou trait d'union → majuscule
            if prev in (' ', '-', '''') then
                set resultat = concat(resultat, upper(c));
            else
                set resultat = concat(resultat, lower(c));
            end if;
            set prev = c;
            set i = i + 1;
        end while;

    return resultat;
end;
$$