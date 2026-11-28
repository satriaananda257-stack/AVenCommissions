import { Response } from "express";
import { AuthRequest } from "../../config/middleware/auth.middleware";
import { db } from "../../config/db";
import { reviewsTable, commissionsTable, usersTable, servicesTable } from "../../config/schema";
import { avg, eq } from "drizzle-orm";
import { z } from "zod";

const createReviewSchema = z.object({
    rating: z.number().int().min(1).max(5),
    comment: z.string().max(1000).optional(),
});

const commissionIdSchema = z.object({ commissionId: z.coerce.number().int().positive() });
const artistIdSchema = z.object({ artistId: z.coerce.number().int().positive() });
const serviceIdSchema = z.object({ serviceId: z.coerce.number().int().positive() });

export class ReviewsController {
    // CREATE REVIEW (customer, setelah commission completed)
    createReview = async (req: AuthRequest, res: Response) => {
        try {
            const { commissionId } = commissionIdSchema.parse(req.params);
            const { rating, comment } = createReviewSchema.parse(req.body);
            const customerId = req.user!.id;

            const commission = await db.query.commissionsTable.findFirst({
                where: eq(commissionsTable.id, commissionId),
            });

            if (!commission) return res.status(404).json({ success: false, message: "Commission tidak ditemukan" });
            if (commission.customerId !== customerId) return res.status(403).json({ success: false, message: "Forbidden" });
            if (commission.status !== "completed") {
                return res.status(400).json({ success: false, message: "Commission belum selesai" });
            }

            const existing = await db.query.reviewsTable.findFirst({
                where: eq(reviewsTable.commissionId, commissionId),
            });
            if (existing) return res.status(409).json({ success: false, message: "Review sudah ada" });

            const [inserted] = await db
                .insert(reviewsTable)
                .values({ commissionId, customerId, artistId: commission.artistId, rating, comment })
                .$returningId();

            const review = await db.query.reviewsTable.findFirst({ where: eq(reviewsTable.id, inserted.id) });

            return res.status(201).json({ success: true, message: "Review created", data: { review } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // GET REVIEWS BY ARTIST (public) — tampil di halaman profil artist
    getReviewsByArtist = async (req: AuthRequest, res: Response) => {
        try {
            const { artistId } = artistIdSchema.parse(req.params);

            const reviews = await db
                .select({
                    id: reviewsTable.id,
                    rating: reviewsTable.rating,
                    comment: reviewsTable.comment,
                    customerId: reviewsTable.customerId,
                    customerUsername: usersTable.username,
                    customerProfilePicture: usersTable.profilePicture,
                    commissionId: reviewsTable.commissionId,
                })
                .from(reviewsTable)
                .innerJoin(usersTable, eq(reviewsTable.customerId, usersTable.id))
                .where(eq(reviewsTable.artistId, artistId));

            // Hitung rata-rata rating
            const [{ avgRating }] = await db
                .select({ avgRating: avg(reviewsTable.rating) })
                .from(reviewsTable)
                .where(eq(reviewsTable.artistId, artistId));

            return res.json({
                success: true,
                message: "Reviews retrieved",
                data: {
                    reviews,
                    totalReviews: reviews.length,
                    averageRating: avgRating ? Number(Number(avgRating).toFixed(1)) : null,
                },
            });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // GET REVIEWS BY SERVICE (public) — calon pembeli lihat review sebelum order
    getReviewsByService = async (req: AuthRequest, res: Response) => {
        try {
            const { serviceId } = serviceIdSchema.parse(req.params);

            // Cek service ada
            const service = await db.query.servicesTable.findFirst({
                where: eq(servicesTable.id, serviceId),
            });
            if (!service) return res.status(404).json({ success: false, message: "Service tidak ditemukan" });

            // Reviews berdasarkan commission yang pakai service ini
            const reviews = await db
                .select({
                    id: reviewsTable.id,
                    rating: reviewsTable.rating,
                    comment: reviewsTable.comment,
                    customerId: reviewsTable.customerId,
                    customerUsername: usersTable.username,
                    customerProfilePicture: usersTable.profilePicture,
                    commissionId: reviewsTable.commissionId,
                })
                .from(reviewsTable)
                .innerJoin(usersTable, eq(reviewsTable.customerId, usersTable.id))
                .innerJoin(commissionsTable, eq(reviewsTable.commissionId, commissionsTable.id))
                .where(eq(commissionsTable.serviceId, serviceId));

            const [{ avgRating }] = await db
                .select({ avgRating: avg(reviewsTable.rating) })
                .from(reviewsTable)
                .innerJoin(commissionsTable, eq(reviewsTable.commissionId, commissionsTable.id))
                .where(eq(commissionsTable.serviceId, serviceId));

            return res.json({
                success: true,
                message: "Reviews retrieved",
                data: {
                    reviews,
                    totalReviews: reviews.length,
                    averageRating: avgRating ? Number(Number(avgRating).toFixed(1)) : null,
                },
            });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };
}

export default new ReviewsController();
