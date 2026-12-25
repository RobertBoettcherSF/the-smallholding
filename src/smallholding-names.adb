package body Smallholding.Names is

   --  Bounds of name I inside All_Names (fields end with '|').
   function Field_Start (I : Name_Index) return Positive is
      Field : Natural := 1;
   begin
      if I = 1 then
         return All_Names'First;
      end if;
      for K in All_Names'Range loop
         if All_Names (K) = '|' then
            Field := Field + 1;
            if Field = I then
               return K + 1;
            end if;
         end if;
      end loop;
      return All_Names'Last;
   end Field_Start;

   function First (I : Name_Index) return Positive is (Field_Start (I));

   function Last (I : Name_Index) return Natural is
      K : Positive := Field_Start (I);
   begin
      while K <= All_Names'Last and then All_Names (K) /= '|' loop
         K := K + 1;
      end loop;
      return K - 1;
   end Last;

end Smallholding.Names;
