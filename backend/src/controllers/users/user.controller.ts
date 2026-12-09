import { Response } from "express";
import { AuthRequest } from "../../config/middleware/auth.middleware";
import { updateProfileSchema, userParamSchema } from "../../validations/profile.validation";
import { db } from "../../config/db";
import { usersTable, artistProfilesTable, likedTable } from "../../config/schema";
import { and, eq } from "drizzle-orm";
import { uploadToCloudinary } from "../../services/cloudinary.services";

export class UsersController {
    getMyProfile = async (req: AuthRequest, res: Response) => {
        try {
            const userId = req.user!.id;
            const user = await this._buildProfile(userId);
            if (!user) return res.status(404).json({ success: false, message: "User tidak ditemukan" });
            return res.json({ success: true, message: "Profile retrieved", data: { user } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    getUserProfile = async (req: AuthRequest, res: Response) => {
        try {
            const { id } = userParamSchema.parse(req.params);
            const user = await this._buildProfile(id);
            if (!user) return res.status(404).json({ success: false, message: "User tidak ditemukan" });
            return res.json({ success: true, message: "Profile retrieved", data: { user } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    updateMyProfile = async (req: AuthRequest, res: Response) => {
        try {
            const userId = req.user!.id;
            const validated = updateProfileSchema.parse(req.body);

            // Handle profile picture upload
            let profilePicture: string | undefined;
            const files = req.files as { [fieldname: string]: Express.Multer.File[] } | undefined;
            const singleFile = req.file;

            const profileFile = files?.['profilePicture']?.[0] ?? (singleFile?.fieldname === 'profilePicture' ? singleFile : undefined);
            const bannerFile = files?.['bannerImage']?.[0] ?? (singleFile?.fieldname === 'bannerImage' ? singleFile : undefined);

            if (profileFile) {
                const result = await uploadToCloudinary(profileFile.buffer);
                profilePicture = result.secure_url;
            } else if (singleFile && !bannerFile) {
                // Legacy: single file upload treated as profile picture
                const result = await uploadToCloudinary(singleFile.buffer);
                profilePicture = result.secure_url;
            }

            // Update users table
            await db.update(usersTable).set({
                ...(validated.username && { username: validated.username }),
                ...(profilePicture && { profilePicture }),
            }).where(eq(usersTable.id, userId));

            // Update or insert artist profile if artist
            const user = await db.query.usersTable.findFirst({ where: eq(usersTable.id, userId) });
            if (user?.role === 'artist') {
                let bannerImageUrl: string | undefined;
                if (bannerFile) {
                    const result = await uploadToCloudinary(bannerFile.buffer);
                    bannerImageUrl = result.secure_url;
                }

                const existing = await db.query.artistProfilesTable.findFirst({ where: eq(artistProfilesTable.userId, userId) });
                if (existing) {
                    await db.update(artistProfilesTable).set({
                        ...(validated.bio !== undefined && { bio: validated.bio }),
                        ...(validated.portfolioUrl !== undefined && { portfolioUrl: validated.portfolioUrl }),
                        ...(bannerImageUrl && { bannerImage: bannerImageUrl }),
                    }).where(eq(artistProfilesTable.userId, userId));
                } else {
                    await db.insert(artistProfilesTable).values({
                        userId,
                        bio: validated.bio ?? null,
                        portfolioUrl: validated.portfolioUrl ?? null,
                        bannerImage: bannerImageUrl ?? null,
                        isAvailable: true,
                    });
                }
            }

            const updatedUser = await this._buildProfile(userId);
            return res.json({ success: true, message: "Profile updated", data: { user: updatedUser } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // GET semua artist yang dilike user
    getMyLiked = async (req: AuthRequest, res: Response) => {
        try {
            const userId = req.user!.id;
            const liked = await db
                .select({
                    artistId: usersTable.id,
                    username: usersTable.username,
                    profilePicture: usersTable.profilePicture,
                    bio: artistProfilesTable.bio,
                    portfolioUrl: artistProfilesTable.portfolioUrl,
                    isAvailable: artistProfilesTable.isAvailable,
                })
                .from(likedTable)
                .innerJoin(usersTable, eq(likedTable.artistId, usersTable.id))
                .leftJoin(artistProfilesTable, eq(likedTable.artistId, artistProfilesTable.userId))
                .where(eq(likedTable.userId, userId));
            return res.json({ success: true, message: "Liked retrieved", data: { liked } });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // Like artist
    likeArtist = async (req: AuthRequest, res: Response) => {
        try {
            const { id: artistId } = userParamSchema.parse(req.params);
            const userId = req.user!.id;
            if (userId === artistId) return res.status(400).json({ success: false, message: "Tidak bisa like diri sendiri" });
            const existing = await db.select().from(likedTable).where(and(eq(likedTable.userId, userId), eq(likedTable.artistId, artistId)));
            if (existing.length > 0) return res.status(409).json({ success: false, message: "Artist sudah di-like" });
            await db.insert(likedTable).values({ userId, artistId });
            return res.status(201).json({ success: true, message: "Artist liked" });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // Unlike artist
    unlikeArtist = async (req: AuthRequest, res: Response) => {
        try {
            const { id: artistId } = userParamSchema.parse(req.params);
            const userId = req.user!.id;
            await db.delete(likedTable).where(and(eq(likedTable.userId, userId), eq(likedTable.artistId, artistId)));
            return res.json({ success: true, message: "Artist unliked" });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    private _buildProfile = async (userId: number) => {
        const [user] = await db
            .select({
                id: usersTable.id,
                username: usersTable.username,
                email: usersTable.email,
                role: usersTable.role,
                profilePicture: usersTable.profilePicture,
                createdAt: usersTable.createdAt,
            })
            .from(usersTable)
            .where(eq(usersTable.id, userId));
        if (!user) return null;
        if (user.role === "artist") {
            const artistProfile = await db.query.artistProfilesTable.findFirst({ where: eq(artistProfilesTable.userId, userId) });
            return { ...user, artistProfile: artistProfile ?? null };
        }
        return user;
    };
}

export default new UsersController();
