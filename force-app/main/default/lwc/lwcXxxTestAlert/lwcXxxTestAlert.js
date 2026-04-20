import id from '@salesforce/user/Id';
import { LightningElement } from 'lwc';

export default class LwcXxxTestAlert extends LightningElement {
    alerts = [
        {
            id: 1,
            title: "Mon titre",
            body: "Lorem ipsum dolor sit amet consectetur adipisicing elit. Modi, a sed. Dignissimos ipsa et velit? Blanditiis aincidunt.",
            type: "info"
        },
        {
            id: 2,
            title: "Mon titre",
            body: "Lorem ipsum dolor sit amet consectetur adipisicing elit. Modi, a sed. Dignissimos ipsa et velit? Blanditiis aincidunt.",
            type: "error"
        },
        {
            id: 3,
            title: "Mon titre",
            body: "Lorem ipsum dolor sit amet consectetur adipisicing elit. Modi, a sed. Dignissimos ipsa et velit? Blanditiis aincidunt.",
            type: "warning"
        },
        {
            id: 4,
            title: "Mon titre",
            body: "Lorem ipsum dolor sit amet consectetur adipisicing elit. Modi, a sed. Dignissimos ipsa et velit? Blanditiis aincidunt.",
            type: "success"
        }
    ]
}