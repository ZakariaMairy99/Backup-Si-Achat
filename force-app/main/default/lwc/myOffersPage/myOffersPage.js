import { LightningElement } from 'lwc';
import { offers } from 'c/dataService';

export default class MyOffersPage extends LightningElement {
    offers = offers;
}