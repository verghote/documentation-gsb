use gsb;

drop trigger if exists avantMajEchantillon;

# la modification d'un échantillon n'est pas autorisée, même par le compte root (pour conserver l'historique des échantillons présentés lors des visites)

delimiter $$

-- Création du trigger avantMajEchantillon
create trigger avantMajEchantillon
    before update
    on Echantillon
    for each row
begin
    SIGNAL sqlstate '45000' set message_text = 'La modification n''est pas autorisée';
end;

$$


