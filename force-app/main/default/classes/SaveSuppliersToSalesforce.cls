public class SaveSuppliersToSalesforce {

    public class Input {
        @InvocableVariable
        public String suppliersJson;
    }

    public class Output {
        @InvocableVariable
        public String result;
    }

    @InvocableMethod(label='Save Suppliers as Leads')
    public static List<Output> run(List<Input> inputs) {

        String rawJson = inputs[0].suppliersJson;

        Map<String, Object> body =
            (Map<String, Object>) JSON.deserializeUntyped(rawJson);

        List<Object> suppliers = (List<Object>) body.get('suppliers');

        List<Lead> toInsert = new List<Lead>();

        // ==================================================
        // GET EXISTING ICE VALUES (to avoid duplicates)
        // ==================================================
        Set<Decimal> existingICE = new Set<Decimal>();

        for (Lead ldb : [
            SELECT Identifiant_Commun_de_l_Entreprise_ICE__c
            FROM Lead
            WHERE Identifiant_Commun_de_l_Entreprise_ICE__c != null
        ]) {
            existingICE.add(ldb.Identifiant_Commun_de_l_Entreprise_ICE__c);
        }

        for (Object s : suppliers) {

            Map<String, Object> sup = (Map<String, Object>) s;

            Lead l = new Lead();

            // =========================
            // REQUIRED LEAD FIELDS
            // =========================
            l.LastName = String.valueOf(sup.get('name'));
            l.Company  = 'Fournisseur';

            l.Phone = String.valueOf(sup.get('phone'));
            l.Email = String.valueOf(sup.get('email'));

            // =========================
            // ICE FIELD (SAFE + UNIQUE)
            // =========================
            String iceStr = (String) sup.get('ice');
            Decimal iceValue;

            if (String.isBlank(iceStr)) {
                iceValue = Math.abs(Crypto.getRandomInteger());
            } else {
                try {
                    iceValue = Decimal.valueOf(iceStr);
                } catch (Exception e) {
                    iceValue = Math.abs(Crypto.getRandomInteger());
                }
            }

            // ensure uniqueness
            while (existingICE.contains(iceValue)) {
                iceValue = Math.abs(Crypto.getRandomInteger());
            }

            existingICE.add(iceValue);

            l.Identifiant_Commun_de_l_Entreprise_ICE__c = iceValue;

            toInsert.add(l);
        }

        // =========================
        // INSERT SAFELY
        // =========================
        if (!toInsert.isEmpty()) {
            insert toInsert;
        }

        Output o = new Output();
        o.result = toInsert.size() + ' fournisseurs ajoutés avec succès en tant que Leads.';

        return new List<Output>{o};
    }
}