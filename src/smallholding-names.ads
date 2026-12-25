--  Curated attested Sumerian naming patterns (design section 6.3).
--  Men's names often begin ur- or lugal-, women's geme- or nin-.
--  Names of famous rulers are kept out of the random pools; the fixed
--  founding household is listed separately.
package Smallholding.Names is
   pragma Pure;

   Count : constant := 33;
   subtype Name_Index is Integer range 1 .. Count;

   First_Male       : constant := 1;   --  random pool, men
   Last_Male        : constant := 16;
   First_Female     : constant := 17;  --  random pool, women
   Last_Female      : constant := 27;
   --  Fixed names of the founding household (not drawn at random).
   Ur_Bau      : constant := 2;
   Lu_Duga     : constant := 10;
   Lugal_Ushum : constant := 28;
   En_Metena   : constant := 29;
   Ur_Namma    : constant := 30;
   Nin_Kagina  : constant := 31;
   Geme_Nanna  : constant := 32;
   Nin_Shubur  : constant := 33;

   All_Names : constant String :=
     "Ur-Nanshe|Ur-Bau|Ur-Ningirsu|Ur-Enlil|Arad-Nanna|Lugal-ezem|" &
     "Lugal-hegal|Lugal-engar-zi|Engar-zi|Lu-duga|Shesh-kalla|Zi-kalla|" &
     "Nanna-saga|Utu-ursag|Akurgal|Dada|" &
     "Geme-Bau|Geme-Ningal|Geme-Dumuzi|Geme-lugal|Nin-kalla|" &
     "Nin-shaglatuku|Nin-entargu|Ama-kalla|Nin-danumea|Inanna-dingirgu|" &
     "Munus-iggal|" &
     "Lugal-ushum|En-metena|Ur-Namma|Nin-kagina|Geme-Nanna|Nin-shubur|";
   --  Name I is All_Names (First (I) .. Last (I)).
   --  A Name_Ref of Custom means the founder name the player typed.
   Custom : constant := 64;

   function First (I : Name_Index) return Positive;
   function Last (I : Name_Index) return Natural;
   function Is_Female (I : Name_Index) return Boolean is
     (I in First_Female .. Last_Female or else I >= Nin_Kagina);

end Smallholding.Names;
