public class N8NCallout {
    @future(callout=true)
    public static void callAPI(String product, String country) {
        Http http = new Http();
        HttpRequest req = new HttpRequest();

        req.setEndpoint('https://fournisseur-n8n.app.n8n.cloud/webhook/search-suppliers');
        req.setMethod('POST');
        req.setHeader('Content-Type','application/json');

        req.setBody('{"product":"' + product + '","country":"' + country + '"}');

        HttpResponse res = http.send(req);
    }
}