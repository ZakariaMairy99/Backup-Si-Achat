public class N8NSearchAgent {
    public class Input {
        @InvocableVariable
        public String product;
        @InvocableVariable
        public String country;
    }
    public class Output {
        @InvocableVariable
        public String result;
    }
    @InvocableMethod(label='Search Suppliers via N8N')
    public static List<Output> run(List<Input> inputs) {
        Input i = inputs[0];
        Http http = new Http();
        HttpRequest req = new HttpRequest();
		req.setEndpoint('https://fournisseur-n8n.app.n8n.cloud/webhook/cb005e32-a69b-4c76-bf60-5cdfeb17004e');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody('{"product":"' + i.product + '","country":"' + i.country + '"}');
        HttpResponse res = http.send(req);
        
        // Parser le JSON
        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        List<Object> suppliers = (List<Object>) body.get('suppliers');
        
        // Formatter en texte lisible
        String formatted = '📦 Fournisseurs trouvés :\n\n';
        Integer num = 1;
        for (Object s : suppliers) {
            Map<String, Object> sup = (Map<String, Object>) s;
            formatted += num + '. ' + sup.get('name') + '\n';
            formatted += '   📧 Email : ' + (sup.get('email') != null ? sup.get('email') : 'Non disponible') + '\n';
            formatted += '   📞 Tél : ' + (sup.get('phone') != null ? sup.get('phone') : 'Non disponible') + '\n\n';
            num++;
        }
        
        Output o = new Output();
        o.result = formatted;
        return new List<Output>{o};
    }
}