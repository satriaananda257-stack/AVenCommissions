import { Response } from "express";
import { AuthRequest } from "../../config/middleware/auth.middleware";
import { db } from "../../config/db";
import {
    commissionsTable,
    commissionFilesTable,
    servicesTable,
    usersTable,
    notificationsTable,
} from "../../config/schema";
import { eq } from "drizzle-orm";
import { z } from "zod";
import { uploadToCloudinary } from "../../services/cloudinary.services";

const createCommissionSchema = z.object({
    serviceId: z.coerce.number().int().positive(),
    customerName: z.string().min(1),
    license: z.enum(["Personal", "Commercial: Content (+50%)", "Commercial: Merchandising (+100%)"]),
    referenceLinks: z.string().array().default([]),
    streamPermission: z.string().min(1),
    deadline: z.string().nullish(),
    extraInfo: z.string().default(""),
});

const commissionIdSchema = z.object({ id: z.coerce.number().int().positive() });

const updateStatusSchema = z.object({
    status: z.enum(["pending", "in_progress", "revision", "completed", "cancelled"]),
});

const STATUS_LABEL: Record<string, string> = {
    pending: "Pending",
    in_progress: "In Progress",
    revision: "Revision",
    completed: "Completed",
    cancelled: "Cancelled",
};

export class CommissionsController {
    // CREATE COMMISSION (customer)
    createCommission = async (req: AuthRequest, res: Response) => {
        try {
            const customerId = req.user!.id;
            const parsed = createCommissionSchema.parse(req.body);
            const { serviceId, customerName, license, referenceLinks, streamPermission, deadline, extraInfo } = parsed;

            const service = await db.query.servicesTable.findFirst({ where: eq(servicesTable.id, serviceId) });
            if (!service) return res.status(404).json({ success: false, message: "Service tidak ditemukan" });

            // Simpan semua field terstruktur sebagai JSON di kolom description
            const descriptionJson = JSON.stringify({
                customerName,
                license,
                referenceLinks: referenceLinks ?? [],
                streamPermission,
                deadline: deadline ?? null,
                extraInfo: extraInfo ?? "",
            });

            const [inserted] = await db
                .insert(commissionsTable)
                .values({
                    customerId,
                    artistId: service.artistId,
                    serviceId,
                    description: descriptionJson,
                    totalPrice: service.price,
                })
                .$returningId();

            const commission = await db.query.commissionsTable.findFirst({
                where: eq(commissionsTable.id, inserted.id),
            });

            return res.status(201).json({ success: true, message: "Commission created", data: { commission } });
        } catch (error) {
            console.error("[createCommission] Error:", error);
            if (error instanceof z.ZodError) {
                return res.status(400).json({ success: false, message: "Data tidak valid", errors: (error as z.ZodError).issues });
            }
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // GET MY COMMISSIONS (as customer)
    getMyCommissionsAsCustomer = async (req: AuthRequest, res: Response) => {
        try {
            const customerId = req.user!.id;

            const commissions = await db
                .select({
                    id: commissionsTable.id,
                    description: commissionsTable.description,
                    totalPrice: commissionsTable.totalPrice,
                    status: commissionsTable.status,
                    createdAt: commissionsTable.createdAt,
                    serviceId: servicesTable.id,
                    serviceTitle: servicesTable.title,
                    serviceThumbnail: servicesTable.thumbnail,
                    artistId: usersTable.id,
                    artistUsername: usersTable.username,
                })
                .from(commissionsTable)
                .innerJoin(servicesTable, eq(commissionsTable.serviceId, servicesTable.id))
                .innerJoin(usersTable, eq(commissionsTable.artistId, usersTable.id))
                .where(eq(commissionsTable.customerId, customerId));

            return res.json({ success: true, message: "Commissions retrieved", data: { commissions } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // GET MY COMMISSIONS (as artist)
    getMyCommissionsAsArtist = async (req: AuthRequest, res: Response) => {
        try {
            const artistId = req.user!.id;

            const rows = await db
                .select({
                    id: commissionsTable.id,
                    description: commissionsTable.description,
                    totalPrice: commissionsTable.totalPrice,
                    status: commissionsTable.status,
                    createdAt: commissionsTable.createdAt,
                    serviceId: servicesTable.id,
                    serviceTitle: servicesTable.title,
                    serviceThumbnail: servicesTable.thumbnail,
                    customerId: commissionsTable.customerId,
                    customerUsername: usersTable.username,
                    customerEmail: usersTable.email,
                })
                .from(commissionsTable)
                .innerJoin(servicesTable, eq(commissionsTable.serviceId, servicesTable.id))
                .innerJoin(usersTable, eq(commissionsTable.customerId, usersTable.id))
                .where(eq(commissionsTable.artistId, artistId));

            // Parse structured description JSON for each commission
            const commissions = rows.map((row) => {
                let parsedDetails: Record<string, unknown> = {};
                try { parsedDetails = JSON.parse(row.description); } catch {}
                return { ...row, details: parsedDetails };
            });

            return res.json({ success: true, message: "Commissions retrieved", data: { commissions } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // GET COMMISSION BY ID
    getCommissionById = async (req: AuthRequest, res: Response) => {
        try {
            const { id } = commissionIdSchema.parse(req.params);
            const userId = req.user!.id;

            const commission = await db.query.commissionsTable.findFirst({
                where: eq(commissionsTable.id, id),
            });

            if (!commission) return res.status(404).json({ success: false, message: "Commission tidak ditemukan" });
            if (commission.customerId !== userId && commission.artistId !== userId) {
                return res.status(403).json({ success: false, message: "Forbidden" });
            }

            const files = await db.select().from(commissionFilesTable)
                .where(eq(commissionFilesTable.commissionId, id));

            return res.json({ success: true, message: "Commission retrieved", data: { commission, files } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // UPDATE STATUS (artist only)
    updateStatus = async (req: AuthRequest, res: Response) => {
        try {
            const { id } = commissionIdSchema.parse(req.params);
            const { status } = updateStatusSchema.parse(req.body);
            const artistId = req.user!.id;

            const commission = await db.query.commissionsTable.findFirst({ where: eq(commissionsTable.id, id) });
            if (!commission) return res.status(404).json({ success: false, message: "Commission tidak ditemukan" });
            if (commission.artistId !== artistId) return res.status(403).json({ success: false, message: "Forbidden" });

            await db.update(commissionsTable).set({ status }).where(eq(commissionsTable.id, id));

            // Get service title for the message
            const service = await db.query.servicesTable.findFirst({ where: eq(servicesTable.id, commission.serviceId) });
            const serviceTitle = service?.title ?? "Commission";
            const statusLabel = STATUS_LABEL[status] ?? status;

            // Create notification for customer
            await db.insert(notificationsTable).values({
                userId: commission.customerId,
                commissionId: id,
                type: "status_changed",
                message: `Status commission "${serviceTitle}" berubah menjadi ${statusLabel}.`,
                fileUrl: null,
                isRead: false,
            });

            return res.json({ success: true, message: "Status updated", data: { status } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // GET FILES for a commission
    getCommissionFiles = async (req: AuthRequest, res: Response) => {
        try {
            const { id } = commissionIdSchema.parse(req.params);
            const userId = req.user!.id;

            const commission = await db.query.commissionsTable.findFirst({
                where: eq(commissionsTable.id, id),
            });

            if (!commission) return res.status(404).json({ success: false, message: "Commission tidak ditemukan" });
            if (commission.customerId !== userId && commission.artistId !== userId) {
                return res.status(403).json({ success: false, message: "Forbidden" });
            }

            const files = await db
                .select()
                .from(commissionFilesTable)
                .where(eq(commissionFilesTable.commissionId, id));

            return res.json({ success: true, message: "Files retrieved", data: { files } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // UPLOAD FILE (reference or result)
    uploadFile = async (req: AuthRequest, res: Response) => {
        try {
            const { id } = commissionIdSchema.parse(req.params);
            const fileType = z.enum(["reference", "result"]).parse(req.body.fileType);
            const userId = req.user!.id;

            const commission = await db.query.commissionsTable.findFirst({ where: eq(commissionsTable.id, id) });
            if (!commission) return res.status(404).json({ success: false, message: "Commission tidak ditemukan" });
            if (commission.customerId !== userId && commission.artistId !== userId) {
                return res.status(403).json({ success: false, message: "Forbidden" });
            }

            if (!req.file) return res.status(400).json({ success: false, message: "File tidak ada" });

            const result = await uploadToCloudinary(req.file.buffer);
            const [inserted] = await db
                .insert(commissionFilesTable)
                .values({ commissionId: id, fileUrl: result.secure_url, fileType })
                .$returningId();

            // If artist uploads result, notify the customer
            if (fileType === "result" && commission.artistId === userId) {
                const service = await db.query.servicesTable.findFirst({ where: eq(servicesTable.id, commission.serviceId) });
                const serviceTitle = service?.title ?? "Commission";

                await db.insert(notificationsTable).values({
                    userId: commission.customerId,
                    commissionId: id,
                    type: "result_uploaded",
                    message: `Artist telah mengirim hasil art untuk "${serviceTitle}". Tap untuk melihat dan download.`,
                    fileUrl: result.secure_url,
                    isRead: false,
                });
            }

            return res.status(201).json({
                success: true,
                message: "File uploaded",
                data: { fileId: inserted.id, fileUrl: result.secure_url, fileType },
            });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };
}

export default new CommissionsController();
