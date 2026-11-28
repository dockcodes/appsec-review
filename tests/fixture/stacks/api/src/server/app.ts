import express from 'express';
import methodOverride from 'method-override';

export const app = express();
app.use(express.json({ limit: '100kb' }));
app.use(methodOverride('X-HTTP-Method-Override'));
