public class N8NSearchQueueable implements Queueable, Database.AllowsCallouts {

    public String product;
    public String country;

    public N8NSearchQueueable(String product, String country) {
        this.product = product;
        this.country = country;
    }

    public void execute(QueueableContext context) {

        Http http = new Http();
        HttpRequest req = new HttpRequest();

        req.setEndpoint('https://fournisseur-n8n.app.n8n.cloud/webhook/cb005e32-a69b-4c76-bf60-5cdfeb17004e');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');

        req.setBody(
            '{"product":"' + product + '","country":"' + country + '"}'
        );

        HttpResponse res = http.send(req);

        System.debug('N8N RESPONSE: ' + res.getBody());
    }
}