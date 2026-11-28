import { Request, Response } from "express";
import { AuthRequest } from "../../config/middleware/auth.middleware";
import { db } from "../../config/db";
import { categoriesTable } from "../../config/schema";
import { eq } from "drizzle-orm";
import { z } from "zod";

const createCategorySchema = z.object({
    name: z.string().min(1).max(100),
});

const categoryIdSchema = z.object({
    id: z.coerce.number().int().positive(),
});

export class CategoriesController {
    // GET all categories (public)
    getAll = async (_req: Request, res: Response) => {
        try {
            const categories = await db.select().from(categoriesTable);
            return res.json({ success: true, message: "Categories retrieved", data: { categories } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // CREATE category (admin only)
    create = async (req: AuthRequest, res: Response) => {
        try {
            const { name } = createCategorySchema.parse(req.body);

            const existing = await db.query.categoriesTable.findFirst({
                where: eq(categoriesTable.name, name),
            });
            if (existing) return res.status(409).json({ success: false, message: "Kategori sudah ada" });

            const [inserted] = await db.insert(categoriesTable).values({ name }).$returningId();
            const category = await db.query.categoriesTable.findFirst({
                where: eq(categoriesTable.id, inserted.id),
            });

            return res.status(201).json({ success: true, message: "Category created", data: { category } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // UPDATE category (admin only)
    update = async (req: AuthRequest, res: Response) => {
        try {
            const { id } = categoryIdSchema.parse(req.params);
            const { name } = createCategorySchema.parse(req.body);

            const existing = await db.query.categoriesTable.findFirst({
                where: eq(categoriesTable.id, id),
            });
            if (!existing) return res.status(404).json({ success: false, message: "Kategori tidak ditemukan" });

            await db.update(categoriesTable).set({ name }).where(eq(categoriesTable.id, id));

            return res.json({ success: true, message: "Category updated", data: { category: { id, name } } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // DELETE category (admin only)
    delete = async (req: AuthRequest, res: Response) => {
        try {
            const { id } = categoryIdSchema.parse(req.params);

            const existing = await db.query.categoriesTable.findFirst({
                where: eq(categoriesTable.id, id),
            });
            if (!existing) return res.status(404).json({ success: false, message: "Kategori tidak ditemukan" });

            await db.delete(categoriesTable).where(eq(categoriesTable.id, id));

            return res.json({ success: true, message: "Category deleted" });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };
}

export default new CategoriesController();
