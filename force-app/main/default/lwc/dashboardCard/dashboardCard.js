import { LightningElement, api } from 'lwc';

export default class DashboardCard extends LightningElement {
    @api title;
    @api value;
    @api icon;
    @api description;
}